import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../debts/domain/entities/customer.dart';
import '../../domain/entities/lan_sync_models.dart';
import '../services/hlc_clock.dart';

enum ClientOpApplyStatus { applied, duplicate, forbidden }

/// Applies immutable [SyncOp]s idempotently inside atomic SQLite transactions
/// with domain-driven conflict resolution:
/// - Sales & Debt Payments: append-only set union by `sync_id`
/// - Stock Changes: commutative delta PN-Counter by `movement.sync_id`
/// - Catalog / Categories: single-writer Host authoritative (enforced `403` on Client push)
/// - Customers: HLC Last-Write-Wins + case-insensitive name tie-breaking
class SyncOpApplier {
  SyncOpApplier(this._db);

  final AppDatabase _db;

  /// Host-side entry point: validates **Mode Kasir Saja** permissions, checks
  /// `sync_journal` idempotency, applies the op, and appends it to `sync_journal`
  /// in a single atomic transaction.
  Future<({ClientOpApplyStatus status, int? seq})> applyAndJournalFromClient(
    SyncOp op,
  ) async {
    if (!op.opType.allowedFromClient) {
      return (status: ClientOpApplyStatus.forbidden, seq: null);
    }

    late ClientOpApplyStatus status;
    int? assignedSeq;

    await _db.transaction(() async {
      final SyncJournalRow? existing = await (_db.select(_db.syncJournal)
            ..where(($SyncJournalTable t) => t.opId.equals(op.opId)))
          .getSingleOrNull();
      if (existing != null) {
        status = ClientOpApplyStatus.duplicate;
        assignedSeq = existing.seq;
        return;
      }

      _db.isApplyingRemoteSync = true;
      try {
        _db.hlcClock.receive(op.hlc);
        await _applySingleOpLocked(op);
      } finally {
        _db.isApplyingRemoteSync = false;
      }

      assignedSeq = await _db.into(_db.syncJournal).insert(
            SyncJournalCompanion.insert(
              opId: op.opId,
              opType: op.opType.name,
              entitySyncId: op.entitySyncId,
              originDeviceId: op.originDeviceId,
              payloadJson: jsonEncode(op.payload),
              hlc: op.hlc,
              receivedAt: DateTime.now().toUtc().toIso8601String(),
            ),
          );
      status = ClientOpApplyStatus.applied;
    });

    return (status: status, seq: assignedSeq);
  }

  /// Client-side entry point: applies a batch of pulled ops from Host in `seq`
  /// order inside a single atomic transaction without echoing to `sync_outbox`.
  Future<int> applyPulledOps(List<SyncOp> ops) async {
    if (ops.isEmpty) return 0;
    int maxSeq = 0;

    await _db.transaction(() async {
      _db.isApplyingRemoteSync = true;
      try {
        for (final SyncOp op in ops) {
          if (op.seq != null && op.seq! > maxSeq) {
            maxSeq = op.seq!;
          }
          _db.hlcClock.receive(op.hlc);
          if (op.originDeviceId == _db.localDeviceId) {
            continue;
          }
          await _applySingleOpLocked(op);
        }
      } finally {
        _db.isApplyingRemoteSync = false;
      }
    });

    return maxSeq;
  }

  Future<void> _applySingleOpLocked(SyncOp op) async {
    switch (op.opType) {
      case SyncOpType.categoryUpsert:
        await _applyCategoryUpsert(op);
      case SyncOpType.categoryDelete:
        await _applyCategoryDelete(op);
      case SyncOpType.productUpsert:
        await _applyProductUpsert(op);
      case SyncOpType.productDelete:
        await _applyProductDelete(op);
      case SyncOpType.stockDelta:
        await _applyStockDelta(op);
      case SyncOpType.customerUpsert:
        await _applyCustomerUpsert(op);
      case SyncOpType.customerDelete:
        await _applyCustomerDelete(op);
      case SyncOpType.saleBundle:
        await _applySaleBundle(op);
      case SyncOpType.voidTxn:
        await _applyVoidTxn(op);
      case SyncOpType.debtPayment:
        await _applyDebtPayment(op);
    }
  }

  Future<void> _applyCategoryUpsert(SyncOp op) async {
    final Map<String, dynamic> p = op.payload;
    final String syncId = '${p['syncId'] ?? op.entitySyncId}'.trim();
    final String name = '${p['name'] ?? ''}'.trim().toLowerCase();
    if (syncId.isEmpty || name.isEmpty) return;

    final CategoryRow? bySyncId = await (_db.select(_db.categories)
          ..where(($CategoriesTable t) => t.syncId.equals(syncId)))
        .getSingleOrNull();
    if (bySyncId != null) {
      if (bySyncId.hlc.isNotEmpty && HlcClock.compare(op.hlc, bySyncId.hlc) < 0) {
        return;
      }
      // Guard unique name collision with another row.
      final CategoryRow? colliding = await (_db.select(_db.categories)
            ..where(($CategoriesTable t) => t.name.equals(name)))
          .getSingleOrNull();
      if (colliding != null && colliding.id != bySyncId.id) {
        await (_db.update(_db.products)
              ..where(($ProductsTable t) => t.categoryId.equals(colliding.id)))
            .write(ProductsCompanion(categoryId: Value<int?>(bySyncId.id)));
        await (_db.delete(_db.categories)
              ..where(($CategoriesTable t) => t.id.equals(colliding.id)))
            .go();
      }
      await (_db.update(_db.categories)
            ..where(($CategoriesTable t) => t.id.equals(bySyncId.id)))
          .write(
        CategoriesCompanion(
          name: Value<String>(name),
          hlc: Value<String>(op.hlc),
          originDeviceId: Value<String>(op.originDeviceId),
        ),
      );
      return;
    }

    final CategoryRow? byName = await (_db.select(_db.categories)
          ..where(($CategoriesTable t) => t.name.equals(name)))
        .getSingleOrNull();
    if (byName != null) {
      await (_db.update(_db.categories)
            ..where(($CategoriesTable t) => t.id.equals(byName.id)))
          .write(
        CategoriesCompanion(
          syncId: Value<String>(syncId),
          hlc: Value<String>(op.hlc),
          originDeviceId: Value<String>(op.originDeviceId),
        ),
      );
      return;
    }

    await _db.into(_db.categories).insert(
          CategoriesCompanion.insert(
            name: name,
            syncId: Value<String>(syncId),
            hlc: Value<String>(op.hlc),
            originDeviceId: Value<String>(op.originDeviceId),
          ),
        );
  }

  Future<void> _applyCategoryDelete(SyncOp op) async {
    final String syncId = '${op.payload['syncId'] ?? op.entitySyncId}'.trim();
    if (syncId.isEmpty) return;
    final CategoryRow? existing = await (_db.select(_db.categories)
          ..where(($CategoriesTable t) => t.syncId.equals(syncId)))
        .getSingleOrNull();
    if (existing == null) return;
    await (_db.update(_db.products)
          ..where(($ProductsTable t) => t.categoryId.equals(existing.id)))
        .write(const ProductsCompanion(categoryId: Value<int?>(null)));
    await (_db.delete(_db.categories)
          ..where(($CategoriesTable t) => t.id.equals(existing.id)))
        .go();
  }

  Future<int?> _resolveCategoryIdBySyncId(String? categorySyncId) async {
    if (categorySyncId == null || categorySyncId.isEmpty) return null;
    final CategoryRow? row = await (_db.select(_db.categories)
          ..where(($CategoriesTable t) => t.syncId.equals(categorySyncId)))
        .getSingleOrNull();
    return row?.id;
  }

  Future<void> _applyProductUpsert(SyncOp op) async {
    final Map<String, dynamic> p = op.payload;
    final String syncId = '${p['syncId'] ?? op.entitySyncId}'.trim();
    final String name = '${p['name'] ?? ''}'.trim();
    if (syncId.isEmpty || name.isEmpty) return;

    final int? categoryId =
        await _resolveCategoryIdBySyncId(p['categorySyncId'] as String?);
    final int price = (p['price'] as num?)?.toInt() ?? 0;
    final int wholesalePrice = (p['wholesalePrice'] as num?)?.toInt() ?? price;
    final int incomingStock = (p['stock'] as num?)?.toInt() ?? 0;
    final int lowStockThreshold = (p['lowStockThreshold'] as num?)?.toInt() ?? 0;
    final String? barcode = p['barcode'] as String?;
    final bool trackStock = (p['trackStock'] as bool?) ?? false;

    final ProductRow? existing = await (_db.select(_db.products)
          ..where(($ProductsTable t) => t.syncId.equals(syncId)))
        .getSingleOrNull();

    if (existing != null) {
      if (existing.hlc.isNotEmpty && HlcClock.compare(op.hlc, existing.hlc) < 0) {
        return;
      }
      // Preserve local stock when trackStock remains enabled so concurrent
      // commutative deltas are never overwritten by a catalog metadata edit.
      final int preservedStock = !trackStock
          ? 0
          : (existing.trackStock ? existing.stock : incomingStock);
      await (_db.update(_db.products)
            ..where(($ProductsTable t) => t.id.equals(existing.id)))
          .write(
        ProductsCompanion(
          name: Value<String>(name),
          categoryId: Value<int?>(categoryId),
          price: Value<int>(price),
          wholesalePrice: Value<int>(wholesalePrice),
          stock: Value<int>(preservedStock),
          lowStockThreshold: Value<int>(trackStock ? lowStockThreshold : 0),
          barcode: Value<String?>(barcode),
          trackStock: Value<bool>(trackStock),
          hlc: Value<String>(op.hlc),
          originDeviceId: Value<String>(op.originDeviceId),
        ),
      );
      return;
    }

    await _db.into(_db.products).insert(
          ProductsCompanion.insert(
            name: name,
            categoryId: Value<int?>(categoryId),
            price: price,
            wholesalePrice: wholesalePrice,
            stock: Value<int>(trackStock ? incomingStock : 0),
            lowStockThreshold: Value<int>(trackStock ? lowStockThreshold : 0),
            barcode: Value<String?>(barcode),
            trackStock: Value<bool>(trackStock),
            syncId: Value<String>(syncId),
            hlc: Value<String>(op.hlc),
            originDeviceId: Value<String>(op.originDeviceId),
          ),
        );
  }

  Future<void> _applyProductDelete(SyncOp op) async {
    final String syncId = '${op.payload['syncId'] ?? op.entitySyncId}'.trim();
    if (syncId.isEmpty) return;
    await (_db.delete(_db.products)
          ..where(($ProductsTable t) => t.syncId.equals(syncId)))
        .go();
  }

  Future<void> _applyStockMovementIdempotent({
    required String movementSyncId,
    required String productSyncId,
    required int delta,
    required String reason,
    required String createdAt,
    required String hlc,
    required String originDeviceId,
    int? localTransactionId,
  }) async {
    if (movementSyncId.isEmpty || productSyncId.isEmpty) return;

    final StockMovementRow? existingMove =
        await (_db.select(_db.stockMovements)
              ..where(
                ($StockMovementsTable t) => t.syncId.equals(movementSyncId),
              ))
            .getSingleOrNull();
    if (existingMove != null) return;

    final ProductRow? product = await (_db.select(_db.products)
          ..where(($ProductsTable t) => t.syncId.equals(productSyncId)))
        .getSingleOrNull();
    if (product == null || !product.trackStock) return;

    final int nextStock = math.max(0, product.stock + delta);
    await (_db.update(_db.products)
          ..where(($ProductsTable t) => t.id.equals(product.id)))
        .write(ProductsCompanion(stock: Value<int>(nextStock)));

    await _db.into(_db.stockMovements).insert(
          StockMovementsCompanion.insert(
            productId: product.id,
            delta: delta,
            reason: reason,
            createdAt: createdAt,
            transactionId: Value<int?>(localTransactionId),
            syncId: Value<String>(movementSyncId),
            hlc: Value<String>(hlc),
            originDeviceId: Value<String>(originDeviceId),
          ),
        );
  }

  Future<void> _applyStockDelta(SyncOp op) async {
    final Map<String, dynamic> p = op.payload;
    await _applyStockMovementIdempotent(
      movementSyncId: '${p['movementSyncId'] ?? op.entitySyncId}'.trim(),
      productSyncId: '${p['productSyncId'] ?? ''}'.trim(),
      delta: (p['delta'] as num?)?.toInt() ?? 0,
      reason: '${p['reason'] ?? 'manual'}',
      createdAt: '${p['createdAt'] ?? DateTime.now().toUtc().toIso8601String()}',
      hlc: op.hlc,
      originDeviceId: op.originDeviceId,
    );
  }

  Future<CustomerRow?> _upsertCustomerRecord({
    required String syncId,
    required String name,
    required String phone,
    required String hlc,
    required String originDeviceId,
  }) async {
    if (syncId.isEmpty || name.trim().isEmpty) return null;
    final String cleanName = name.trim();
    final String cleanPhone = phone.trim();

    final CustomerRow? bySyncId = await (_db.select(_db.customers)
          ..where(($CustomersTable t) => t.syncId.equals(syncId)))
        .getSingleOrNull();
    if (bySyncId != null) {
      if (bySyncId.hlc.isNotEmpty && HlcClock.compare(hlc, bySyncId.hlc) < 0) {
        return bySyncId;
      }
      await (_db.update(_db.customers)
            ..where(($CustomersTable t) => t.id.equals(bySyncId.id)))
          .write(
        CustomersCompanion(
          name: Value<String>(cleanName),
          phone: Value<String>(cleanPhone),
          hlc: Value<String>(hlc),
          originDeviceId: Value<String>(originDeviceId),
        ),
      );
      return (_db.select(_db.customers)
            ..where(($CustomersTable t) => t.id.equals(bySyncId.id)))
          .getSingleOrNull();
    }

    // Check case-insensitive name match to converge offline duplicate creation.
    final List<CustomerRow> allCustomers = await _db.select(_db.customers).get();
    for (final CustomerRow existing in allCustomers) {
      if (existing.name.toLowerCase() == cleanName.toLowerCase()) {
        if (existing.hlc.isEmpty || HlcClock.compare(hlc, existing.hlc) >= 0) {
          await (_db.update(_db.customers)
                ..where(($CustomersTable t) => t.id.equals(existing.id)))
              .write(
            CustomersCompanion(
              name: Value<String>(cleanName),
              phone: Value<String>(
                cleanPhone.isNotEmpty ? cleanPhone : existing.phone,
              ),
              hlc: Value<String>(hlc),
            ),
          );
        }
        return existing;
      }
    }

    final int insertedId = await _db.into(_db.customers).insert(
          CustomersCompanion.insert(
            name: cleanName,
            phone: Value<String>(cleanPhone),
            syncId: Value<String>(syncId),
            hlc: Value<String>(hlc),
            originDeviceId: Value<String>(originDeviceId),
          ),
        );
    return (_db.select(_db.customers)
          ..where(($CustomersTable t) => t.id.equals(insertedId)))
        .getSingleOrNull();
  }

  Future<void> _applyCustomerUpsert(SyncOp op) async {
    final Map<String, dynamic> p = op.payload;
    await _upsertCustomerRecord(
      syncId: '${p['syncId'] ?? op.entitySyncId}'.trim(),
      name: '${p['name'] ?? ''}',
      phone: '${p['phone'] ?? ''}',
      hlc: op.hlc,
      originDeviceId: op.originDeviceId,
    );
  }

  Future<void> _applyCustomerDelete(SyncOp op) async {
    final String syncId = '${op.payload['syncId'] ?? op.entitySyncId}'.trim();
    if (syncId.isEmpty) return;
    final CustomerRow? existing = await (_db.select(_db.customers)
          ..where(($CustomersTable t) => t.syncId.equals(syncId)))
        .getSingleOrNull();
    if (existing == null) return;

    final Expression<int> countExp = _db.debts.id.count();
    final JoinedSelectStatement<$DebtsTable, DebtRow> q =
        _db.selectOnly(_db.debts)
          ..addColumns(<Expression<Object>>[countExp])
          ..where(_db.debts.customerId.equals(existing.id));
    final int debtCount = (await q.getSingle()).read(countExp) ?? 0;
    if (debtCount > 0) return;

    await (_db.delete(_db.customers)
          ..where(($CustomersTable t) => t.id.equals(existing.id)))
        .go();
  }

  Future<void> _applySaleBundle(SyncOp op) async {
    final Map<String, dynamic>? txnMap =
        op.payload['transaction'] as Map<String, dynamic>?;
    if (txnMap == null) return;
    final String txnSyncId = '${txnMap['syncId'] ?? op.entitySyncId}'.trim();
    if (txnSyncId.isEmpty) return;

    final TransactionRow? existingTxn = await (_db.select(_db.transactions)
          ..where(($TransactionsTable t) => t.syncId.equals(txnSyncId)))
        .getSingleOrNull();
    if (existingTxn != null) return;

    final int localTxnId = await _db.into(_db.transactions).insert(
          TransactionsCompanion.insert(
            createdAt: '${txnMap['createdAt'] ?? ''}',
            total: (txnMap['total'] as num?)?.toInt() ?? 0,
            payment: (txnMap['payment'] as num?)?.toInt() ?? 0,
            change: (txnMap['change'] as num?)?.toInt() ?? 0,
            itemCount: (txnMap['itemCount'] as num?)?.toInt() ?? 0,
            paymentType: '${txnMap['paymentType'] ?? 'cash'}',
            syncId: Value<String>(txnSyncId),
            hlc: Value<String>(op.hlc),
            originDeviceId: Value<String>(op.originDeviceId),
          ),
        );

    final List<dynamic> items =
        (op.payload['items'] as List<dynamic>?) ?? const <dynamic>[];
    for (final Map<String, dynamic> item
        in items.whereType<Map<String, dynamic>>()) {
      final String? productSyncId = item['productSyncId'] as String?;
      String resolvedProductId = '${item['rawProductId'] ?? ''}';
      if (productSyncId != null && productSyncId.isNotEmpty) {
        final ProductRow? prod = await (_db.select(_db.products)
              ..where(($ProductsTable t) => t.syncId.equals(productSyncId)))
            .getSingleOrNull();
        if (prod != null) {
          resolvedProductId = prod.id.toString();
        }
      }
      final String itemSyncId =
          '${item['syncId'] ?? SyncIdGenerator.newId()}'.trim();
      await _db.into(_db.transactionItems).insert(
            TransactionItemsCompanion.insert(
              transactionId: localTxnId,
              productId: resolvedProductId,
              name: '${item['name'] ?? ''}',
              price: (item['price'] as num?)?.toInt() ?? 0,
              qty: (item['qty'] as num?)?.toInt() ?? 1,
              syncId: Value<String>(itemSyncId),
              hlc: Value<String>(op.hlc),
              originDeviceId: Value<String>(op.originDeviceId),
            ),
          );
    }

    final List<dynamic> movements =
        (op.payload['stockMovements'] as List<dynamic>?) ?? const <dynamic>[];
    for (final Map<String, dynamic> mv
        in movements.whereType<Map<String, dynamic>>()) {
      await _applyStockMovementIdempotent(
        movementSyncId: '${mv['syncId'] ?? ''}'.trim(),
        productSyncId: '${mv['productSyncId'] ?? ''}'.trim(),
        delta: (mv['delta'] as num?)?.toInt() ?? 0,
        reason: '${mv['reason'] ?? 'sale'}',
        createdAt: '${mv['createdAt'] ?? txnMap['createdAt'] ?? ''}',
        hlc: op.hlc,
        originDeviceId: op.originDeviceId,
        localTransactionId: localTxnId,
      );
    }

    final Map<String, dynamic>? debtMap =
        op.payload['debt'] as Map<String, dynamic>?;
    if (debtMap != null) {
      final String debtSyncId = '${debtMap['syncId'] ?? ''}'.trim();
      final String customerSyncId = '${debtMap['customerSyncId'] ?? ''}'.trim();
      final CustomerRow? customer = await _upsertCustomerRecord(
        syncId: customerSyncId.isNotEmpty
            ? customerSyncId
            : SyncIdGenerator.newId(),
        name: '${debtMap['customerName'] ?? 'Pelanggan'}',
        phone: '${debtMap['customerPhone'] ?? ''}',
        hlc: op.hlc,
        originDeviceId: op.originDeviceId,
      );

      if (customer != null && debtSyncId.isNotEmpty) {
        final DebtRow? existingDebt = await (_db.select(_db.debts)
              ..where(($DebtsTable t) => t.syncId.equals(debtSyncId)))
            .getSingleOrNull();
        final int debtId;
        if (existingDebt != null) {
          debtId = existingDebt.id;
        } else {
          final int amount = (debtMap['amount'] as num?)?.toInt() ?? 0;
          final int paidAmount = (debtMap['paidAmount'] as num?)?.toInt() ?? 0;
          final DebtStatus status = DebtStatus.fromDbString(
            '${debtMap['status'] ?? 'pending'}',
          );
          debtId = await _db.into(_db.debts).insert(
                DebtsCompanion.insert(
                  customerId: customer.id,
                  transactionId: localTxnId,
                  amount: amount,
                  paidAmount: Value<int>(paidAmount),
                  status: status.name,
                  createdAt: '${debtMap['createdAt'] ?? txnMap['createdAt'] ?? ''}',
                  syncId: Value<String>(debtSyncId),
                  hlc: Value<String>(op.hlc),
                  originDeviceId: Value<String>(op.originDeviceId),
                ),
              );
        }

        final Map<String, dynamic>? dpMap =
            op.payload['debtPayment'] as Map<String, dynamic>?;
        if (dpMap != null) {
          final String dpSyncId = '${dpMap['syncId'] ?? ''}'.trim();
          if (dpSyncId.isNotEmpty) {
            final DebtPaymentRow? existingDp =
                await (_db.select(_db.debtPayments)
                      ..where(
                        ($DebtPaymentsTable t) => t.syncId.equals(dpSyncId),
                      ))
                    .getSingleOrNull();
            if (existingDp == null) {
              await _db.into(_db.debtPayments).insert(
                    DebtPaymentsCompanion.insert(
                      debtId: debtId,
                      amount: (dpMap['amount'] as num?)?.toInt() ?? 0,
                      note: Value<String>('${dpMap['note'] ?? ''}'),
                      createdAt:
                          '${dpMap['createdAt'] ?? txnMap['createdAt'] ?? ''}',
                      syncId: Value<String>(dpSyncId),
                      hlc: Value<String>(op.hlc),
                      originDeviceId: Value<String>(op.originDeviceId),
                    ),
                  );
            }
          }
          await _recomputeDebtBalance(debtId);
        }
      }
    }
  }

  Future<void> _applyVoidTxn(SyncOp op) async {
    final String txnSyncId =
        '${op.payload['transactionSyncId'] ?? op.entitySyncId}'.trim();
    if (txnSyncId.isEmpty) return;

    final TransactionRow? existingTxn = await (_db.select(_db.transactions)
          ..where(($TransactionsTable t) => t.syncId.equals(txnSyncId)))
        .getSingleOrNull();

    if (existingTxn != null) {
      final List<DebtRow> linkedDebts = await (_db.select(_db.debts)
            ..where(($DebtsTable t) => t.transactionId.equals(existingTxn.id)))
          .get();
      if (linkedDebts.isNotEmpty) {
        final List<int> debtIds =
            linkedDebts.map((DebtRow d) => d.id).toList(growable: false);
        await (_db.delete(_db.debtPayments)
              ..where(($DebtPaymentsTable t) => t.debtId.isIn(debtIds)))
            .go();
        await (_db.delete(_db.debts)
              ..where(($DebtsTable t) => t.id.isIn(debtIds)))
            .go();
      }
      await (_db.delete(_db.transactionItems)
            ..where(
              ($TransactionItemsTable t) =>
                  t.transactionId.equals(existingTxn.id),
            ))
          .go();
      await (_db.delete(_db.transactions)
            ..where(($TransactionsTable t) => t.id.equals(existingTxn.id)))
          .go();
    }

    final List<dynamic> restored =
        (op.payload['restoredMovements'] as List<dynamic>?) ??
            const <dynamic>[];
    for (final Map<String, dynamic> mv
        in restored.whereType<Map<String, dynamic>>()) {
      await _applyStockMovementIdempotent(
        movementSyncId: '${mv['syncId'] ?? ''}'.trim(),
        productSyncId: '${mv['productSyncId'] ?? ''}'.trim(),
        delta: (mv['delta'] as num?)?.toInt() ?? 0,
        reason: '${mv['reason'] ?? 'void'}',
        createdAt: '${mv['createdAt'] ?? DateTime.now().toUtc().toIso8601String()}',
        hlc: op.hlc,
        originDeviceId: op.originDeviceId,
      );
    }
  }

  Future<void> _applyDebtPayment(SyncOp op) async {
    final Map<String, dynamic> p = op.payload;
    final String paymentSyncId =
        '${p['paymentSyncId'] ?? op.entitySyncId}'.trim();
    final String debtSyncId = '${p['debtSyncId'] ?? ''}'.trim();
    if (paymentSyncId.isEmpty || debtSyncId.isEmpty) return;

    final DebtPaymentRow? existingPayment = await (_db.select(_db.debtPayments)
          ..where(($DebtPaymentsTable t) => t.syncId.equals(paymentSyncId)))
        .getSingleOrNull();
    if (existingPayment != null) return;

    final DebtRow? debt = await (_db.select(_db.debts)
          ..where(($DebtsTable t) => t.syncId.equals(debtSyncId)))
        .getSingleOrNull();
    if (debt == null) return;

    await _db.into(_db.debtPayments).insert(
          DebtPaymentsCompanion.insert(
            debtId: debt.id,
            amount: (p['amount'] as num?)?.toInt() ?? 0,
            note: Value<String>('${p['note'] ?? ''}'),
            createdAt: '${p['createdAt'] ?? DateTime.now().toUtc().toIso8601String()}',
            syncId: Value<String>(paymentSyncId),
            hlc: Value<String>(op.hlc),
            originDeviceId: Value<String>(op.originDeviceId),
          ),
        );

    await _recomputeDebtBalance(debt.id);
  }

  Future<void> _recomputeDebtBalance(int debtId) async {
    final DebtRow? debt = await (_db.select(_db.debts)
          ..where(($DebtsTable t) => t.id.equals(debtId)))
        .getSingleOrNull();
    if (debt == null) return;

    final List<DebtPaymentRow> payments = await (_db.select(_db.debtPayments)
          ..where(($DebtPaymentsTable t) => t.debtId.equals(debtId)))
        .get();
    final int paidTotal = payments.fold<int>(
      0,
      (int sum, DebtPaymentRow r) => sum + r.amount,
    );
    final int clampedPaid = math.min(debt.amount, math.max(0, paidTotal));
    final DebtStatus nextStatus = clampedPaid >= debt.amount
        ? DebtStatus.paid
        : (clampedPaid > 0 ? DebtStatus.partial : DebtStatus.pending);

    await (_db.update(_db.debts)
          ..where(($DebtsTable t) => t.id.equals(debtId)))
        .write(
      DebtsCompanion(
        paidAmount: Value<int>(clampedPaid),
        status: Value<String>(nextStatus.name),
      ),
    );
  }
}
