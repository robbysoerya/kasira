import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/pagination/paginated_result.dart';
import '../../../debts/domain/entities/customer.dart';
import '../../../history/domain/entities/history_entry.dart';
import '../../../lan_sync/data/services/hlc_clock.dart';
import '../../../lan_sync/domain/entities/lan_sync_models.dart';
import '../../../printer/domain/entities/printer_device.dart';
import '../../../products/domain/entities/stock_movement.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/repositories/cashier_repository.dart';

class CashierRepositoryImpl implements CashierRepository {
  CashierRepositoryImpl(this._db);

  final AppDatabase _db;

  HeldCart _toHeldCart(HeldCartRow row) {
    final List<dynamic> rawList =
        (jsonDecode(row.itemsJson) as List<dynamic>?) ?? <dynamic>[];
    final List<CartItem> items = rawList
        .whereType<Map<String, dynamic>>()
        .map(CartItem.fromJson)
        .toList(growable: false);
    return HeldCart(
      id: row.id,
      note: row.note,
      isWholesale: row.isWholesale,
      items: items,
      createdAt: DateTime.parse(row.createdAt),
    );
  }

  TransactionRecord _toTransaction(TransactionRow row) {
    return TransactionRecord(
      id: row.id,
      createdAt: DateTime.parse(row.createdAt),
      total: row.total,
      payment: row.payment,
      change: row.change,
      itemCount: row.itemCount,
      paymentType: PaymentMethodType.fromString(row.paymentType),
    );
  }

  @override
  Stream<List<HeldCart>> watchHeldCarts() {
    return (_db.select(_db.heldCarts)
          ..orderBy(<OrderingTerm Function($HeldCartsTable)>[
            ($HeldCartsTable t) => OrderingTerm.desc(t.createdAt),
          ]))
        .watch()
        .map(
          (List<HeldCartRow> rows) =>
              rows.map(_toHeldCart).toList(growable: false),
        );
  }

  @override
  Future<void> saveHeldCart(HeldCart cart) async {
    await _db.into(_db.heldCarts).insertOnConflictUpdate(
          HeldCartsCompanion.insert(
            id: cart.id,
            note: cart.note,
            isWholesale: Value<bool>(cart.isWholesale),
            itemsJson: jsonEncode(
              cart.items
                  .map((CartItem i) => i.toJson())
                  .toList(growable: false),
            ),
            createdAt: cart.createdAt.toUtc().toIso8601String(),
          ),
        );
  }

  @override
  Future<void> deleteHeldCart(String id) async {
    await (_db.delete(_db.heldCarts)
          ..where(($HeldCartsTable t) => t.id.equals(id)))
        .go();
  }

  Future<
      ({
        List<Map<String, dynamic>> syncItems,
        List<Map<String, dynamic>> syncMovements,
      })> _deductStockAndInsertItems({
    required int transactionId,
    required List<CartItem> items,
    required String nowIso,
    required String hlc,
  }) async {
    final List<Map<String, dynamic>> syncItems = <Map<String, dynamic>>[];
    final List<Map<String, dynamic>> syncMovements = <Map<String, dynamic>>[];

    for (final CartItem item in items) {
      final String itemSyncId = SyncIdGenerator.newId();
      await _db.into(_db.transactionItems).insert(
            TransactionItemsCompanion.insert(
              transactionId: transactionId,
              productId: item.productId,
              name: item.name,
              price: item.price,
              qty: item.qty,
              syncId: Value<String>(itemSyncId),
              hlc: Value<String>(hlc),
              originDeviceId: Value<String>(_db.localDeviceId),
            ),
          );

      String? productSyncId;
      if (!item.isCustom &&
          !item.productId.startsWith(AppConstants.customProductIdPrefix)) {
        final int? numericProductId = int.tryParse(item.productId);
        if (numericProductId != null) {
          final ProductRow? product = await (_db.select(_db.products)
                ..where(($ProductsTable t) => t.id.equals(numericProductId)))
              .getSingleOrNull();
          if (product != null) {
            productSyncId = product.syncId.isNotEmpty ? product.syncId : null;
            if (product.trackStock) {
              final int nextStock = math.max(0, product.stock - item.qty);
              await (_db.update(_db.products)
                    ..where(
                      ($ProductsTable t) => t.id.equals(numericProductId),
                    ))
                  .write(ProductsCompanion(stock: Value<int>(nextStock)));

              final String movementSyncId = SyncIdGenerator.newId();
              await _db.into(_db.stockMovements).insert(
                    StockMovementsCompanion.insert(
                      productId: numericProductId,
                      delta: -item.qty,
                      reason: 'sale',
                      createdAt: nowIso,
                      transactionId: Value<int?>(transactionId),
                      syncId: Value<String>(movementSyncId),
                      hlc: Value<String>(hlc),
                      originDeviceId: Value<String>(_db.localDeviceId),
                    ),
                  );

              if (productSyncId != null) {
                syncMovements.add(<String, dynamic>{
                  'syncId': movementSyncId,
                  'productSyncId': productSyncId,
                  'delta': -item.qty,
                  'reason': 'sale',
                  'createdAt': nowIso,
                });
              }
            }
          }
        }
      }

      syncItems.add(<String, dynamic>{
        'syncId': itemSyncId,
        'productSyncId': productSyncId,
        'rawProductId': item.productId,
        'name': item.name,
        'price': item.price,
        'qty': item.qty,
      });
    }

    return (syncItems: syncItems, syncMovements: syncMovements);
  }

  @override
  Future<Result<ReceiptData>> createCashCheckout({
    required int total,
    required int payment,
    required int change,
    required List<CartItem> items,
  }) async {
    if (items.isEmpty || payment < total) {
      return const ErrorResult<ReceiptData>(
        ValidationFailure('Invalid cash checkout payload'),
      );
    }

    try {
      final DateTime now = DateTime.now().toUtc();
      final String nowIso = now.toIso8601String();
      final String txnSyncId = SyncIdGenerator.newId();
      final String hlc = _db.nextHlc();
      late int txnId;

      await _db.transaction(() async {
        txnId = await _db.into(_db.transactions).insert(
              TransactionsCompanion.insert(
                createdAt: nowIso,
                total: total,
                payment: payment,
                change: change,
                itemCount: items.length,
                paymentType: PaymentMethodType.cash.name,
                syncId: Value<String>(txnSyncId),
                hlc: Value<String>(hlc),
                originDeviceId: Value<String>(_db.localDeviceId),
              ),
            );
        final ({
          List<Map<String, dynamic>> syncItems,
          List<Map<String, dynamic>> syncMovements,
        }) synced = await _deductStockAndInsertItems(
          transactionId: txnId,
          items: items,
          nowIso: nowIso,
          hlc: hlc,
        );
        await _db.recordLocalSyncOp(
          opType: SyncOpType.saleBundle,
          entitySyncId: txnSyncId,
          hlc: hlc,
          payload: <String, dynamic>{
            'transaction': <String, dynamic>{
              'syncId': txnSyncId,
              'createdAt': nowIso,
              'total': total,
              'payment': payment,
              'change': change,
              'itemCount': items.length,
              'paymentType': PaymentMethodType.cash.name,
            },
            'items': synced.syncItems,
            'stockMovements': synced.syncMovements,
          },
        );
      });

      return Success<ReceiptData>(
        ReceiptData(
          transactionId: txnId,
          createdAt: now,
          total: total,
          payment: payment,
          change: change,
          paymentType: PaymentMethodType.cash,
          items: items
              .map((CartItem i) => i.toReceiptLineItem())
              .toList(growable: false),
        ),
      );
    } on Object catch (error) {
      return ErrorResult<ReceiptData>(DatabaseFailure(error.toString()));
    }
  }

  @override
  Future<Result<ReceiptData>> createQrisCheckout({
    required int total,
    required List<CartItem> items,
  }) async {
    if (items.isEmpty) {
      return const ErrorResult<ReceiptData>(
        ValidationFailure('Cart is empty'),
      );
    }

    try {
      final DateTime now = DateTime.now().toUtc();
      final String nowIso = now.toIso8601String();
      final String txnSyncId = SyncIdGenerator.newId();
      final String hlc = _db.nextHlc();
      late int txnId;

      await _db.transaction(() async {
        txnId = await _db.into(_db.transactions).insert(
              TransactionsCompanion.insert(
                createdAt: nowIso,
                total: total,
                payment: total,
                change: 0,
                itemCount: items.length,
                paymentType: PaymentMethodType.qris.name,
                syncId: Value<String>(txnSyncId),
                hlc: Value<String>(hlc),
                originDeviceId: Value<String>(_db.localDeviceId),
              ),
            );
        final ({
          List<Map<String, dynamic>> syncItems,
          List<Map<String, dynamic>> syncMovements,
        }) synced = await _deductStockAndInsertItems(
          transactionId: txnId,
          items: items,
          nowIso: nowIso,
          hlc: hlc,
        );
        await _db.recordLocalSyncOp(
          opType: SyncOpType.saleBundle,
          entitySyncId: txnSyncId,
          hlc: hlc,
          payload: <String, dynamic>{
            'transaction': <String, dynamic>{
              'syncId': txnSyncId,
              'createdAt': nowIso,
              'total': total,
              'payment': total,
              'change': 0,
              'itemCount': items.length,
              'paymentType': PaymentMethodType.qris.name,
            },
            'items': synced.syncItems,
            'stockMovements': synced.syncMovements,
          },
        );
      });

      return Success<ReceiptData>(
        ReceiptData(
          transactionId: txnId,
          createdAt: now,
          total: total,
          payment: total,
          change: 0,
          paymentType: PaymentMethodType.qris,
          items: items
              .map((CartItem i) => i.toReceiptLineItem())
              .toList(growable: false),
        ),
      );
    } on Object catch (error) {
      return ErrorResult<ReceiptData>(DatabaseFailure(error.toString()));
    }
  }

  @override
  Future<Result<ReceiptData>> createDebtCheckout({
    required int total,
    required int downPayment,
    required Customer customer,
    required List<CartItem> items,
  }) async {
    if (items.isEmpty) {
      return const ErrorResult<ReceiptData>(
        ValidationFailure('Cart is empty'),
      );
    }

    try {
      final int clampedDp = downPayment.clamp(0, total);
      final DateTime now = DateTime.now().toUtc();
      final String nowIso = now.toIso8601String();
      final String txnSyncId = SyncIdGenerator.newId();
      final String debtSyncId = SyncIdGenerator.newId();
      final String? dpSyncId = clampedDp > 0 ? SyncIdGenerator.newId() : null;
      final String hlc = _db.nextHlc();
      late int txnId;

      await _db.transaction(() async {
        final CustomerRow? customerRow = await (_db.select(_db.customers)
              ..where(($CustomersTable t) => t.id.equals(customer.id)))
            .getSingleOrNull();
        final String customerSyncId =
            (customerRow != null && customerRow.syncId.isNotEmpty)
                ? customerRow.syncId
                : SyncIdGenerator.newId();

        txnId = await _db.into(_db.transactions).insert(
              TransactionsCompanion.insert(
                createdAt: nowIso,
                total: total,
                payment: clampedDp,
                change: 0,
                itemCount: items.length,
                paymentType: PaymentMethodType.debt.name,
                syncId: Value<String>(txnSyncId),
                hlc: Value<String>(hlc),
                originDeviceId: Value<String>(_db.localDeviceId),
              ),
            );

        final ({
          List<Map<String, dynamic>> syncItems,
          List<Map<String, dynamic>> syncMovements,
        }) synced = await _deductStockAndInsertItems(
          transactionId: txnId,
          items: items,
          nowIso: nowIso,
          hlc: hlc,
        );

        final DebtStatus status = clampedDp >= total
            ? DebtStatus.paid
            : (clampedDp > 0 ? DebtStatus.partial : DebtStatus.pending);

        final int debtId = await _db.into(_db.debts).insert(
              DebtsCompanion.insert(
                customerId: customer.id,
                transactionId: txnId,
                amount: total,
                paidAmount: Value<int>(clampedDp),
                status: status.name,
                createdAt: nowIso,
                syncId: Value<String>(debtSyncId),
                hlc: Value<String>(hlc),
                originDeviceId: Value<String>(_db.localDeviceId),
              ),
            );

        if (clampedDp > 0 && dpSyncId != null) {
          await _db.into(_db.debtPayments).insert(
                DebtPaymentsCompanion.insert(
                  debtId: debtId,
                  amount: clampedDp,
                  note: const Value<String>('DP / Bayar Sebagian'),
                  createdAt: nowIso,
                  syncId: Value<String>(dpSyncId),
                  hlc: Value<String>(hlc),
                  originDeviceId: Value<String>(_db.localDeviceId),
                ),
              );
        }

        await _db.recordLocalSyncOp(
          opType: SyncOpType.saleBundle,
          entitySyncId: txnSyncId,
          hlc: hlc,
          payload: <String, dynamic>{
            'transaction': <String, dynamic>{
              'syncId': txnSyncId,
              'createdAt': nowIso,
              'total': total,
              'payment': clampedDp,
              'change': 0,
              'itemCount': items.length,
              'paymentType': PaymentMethodType.debt.name,
            },
            'items': synced.syncItems,
            'stockMovements': synced.syncMovements,
            'debt': <String, dynamic>{
              'syncId': debtSyncId,
              'customerSyncId': customerSyncId,
              'customerName': customer.name,
              'customerPhone': customer.phone,
              'amount': total,
              'paidAmount': clampedDp,
              'status': status.name,
              'createdAt': nowIso,
            },
            if (clampedDp > 0 && dpSyncId != null)
              'debtPayment': <String, dynamic>{
                'syncId': dpSyncId,
                'amount': clampedDp,
                'note': 'DP / Bayar Sebagian',
                'createdAt': nowIso,
              },
          },
        );
      });

      return Success<ReceiptData>(
        ReceiptData(
          transactionId: txnId,
          createdAt: now,
          total: total,
          payment: clampedDp,
          change: 0,
          paymentType: PaymentMethodType.debt,
          customerName: customer.name,
          items: items
              .map((CartItem i) => i.toReceiptLineItem())
              .toList(growable: false),
        ),
      );
    } on Object catch (error) {
      return ErrorResult<ReceiptData>(DatabaseFailure(error.toString()));
    }
  }

  (String?, String?) _utcDateBounds(DateTime? startDate, DateTime? endDate) {
    final String? startIso = startDate == null
        ? null
        : DateTime(startDate.year, startDate.month, startDate.day)
            .toUtc()
            .toIso8601String();
    final String? endExclusiveIso = endDate == null
        ? null
        : DateTime(endDate.year, endDate.month, endDate.day + 1)
            .toUtc()
            .toIso8601String();
    return (startIso, endExclusiveIso);
  }

  String _dateWhereClause(
    String column,
    String? startIso,
    String? endExclusiveIso,
    List<Variable<Object>> variables,
  ) {
    final List<String> clauses = <String>[];
    if (startIso != null) {
      clauses.add('$column >= ?');
      variables.add(Variable.withString(startIso));
    }
    if (endExclusiveIso != null) {
      clauses.add('$column < ?');
      variables.add(Variable.withString(endExclusiveIso));
    }
    return clauses.isEmpty ? '1 = 1' : clauses.join(' AND ');
  }

  @override
  Future<List<TransactionRecord>> getTransactionsInRange({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final (String? startIso, String? endExclusiveIso) =
        _utcDateBounds(startDate, endDate);

    final SimpleSelectStatement<$TransactionsTable, TransactionRow> query =
        _db.select(_db.transactions);
    if (startIso != null || endExclusiveIso != null) {
      query.where(($TransactionsTable t) {
        Expression<bool> condition = const Constant<bool>(true);
        if (startIso != null) {
          condition = condition & t.createdAt.isBiggerOrEqualValue(startIso);
        }
        if (endExclusiveIso != null) {
          condition =
              condition & t.createdAt.isSmallerThanValue(endExclusiveIso);
        }
        return condition;
      });
    }
    query.orderBy(<OrderingTerm Function($TransactionsTable)>[
      ($TransactionsTable t) => OrderingTerm.desc(t.createdAt),
      ($TransactionsTable t) => OrderingTerm.desc(t.id),
    ]);

    final List<TransactionRow> rows = await query.get();
    return rows.map(_toTransaction).toList(growable: false);
  }

  @override
  Future<HistoryPeriodSummary> getHistoryPeriodSummary({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final (String? startIso, String? endExclusiveIso) =
        _utcDateBounds(startDate, endDate);

    final List<Variable<Object>> summaryVars = <Variable<Object>>[];
    final String txnWhere =
        _dateWhereClause('created_at', startIso, endExclusiveIso, summaryVars);

    final QueryRow summaryRow = await _db.customSelect(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN payment_type = 'cash' THEN total ELSE 0 END), 0) AS cash_revenue,
        COALESCE(SUM(CASE WHEN payment_type = 'cash' THEN 1 ELSE 0 END), 0) AS cash_count,
        COALESCE(SUM(CASE WHEN payment_type = 'qris' THEN total ELSE 0 END), 0) AS qris_revenue,
        COALESCE(SUM(CASE WHEN payment_type = 'qris' THEN 1 ELSE 0 END), 0) AS qris_count,
        COALESCE(SUM(CASE WHEN payment_type = 'debt' THEN total ELSE 0 END), 0) AS debt_sales_total,
        COALESCE(SUM(CASE WHEN payment_type = 'debt' THEN 1 ELSE 0 END), 0) AS debt_count,
        COALESCE(MAX(total), 0) AS largest_txn,
        COUNT(*) AS txn_count
      FROM transactions
      WHERE $txnWhere
      ''',
      variables: summaryVars,
    ).getSingle();

    final int cashRevenue = summaryRow.read<int>('cash_revenue');
    final int qrisRevenue = summaryRow.read<int>('qris_revenue');

    final List<Variable<Object>> bestVars = <Variable<Object>>[];
    final String bestWhere =
        _dateWhereClause('t.created_at', startIso, endExclusiveIso, bestVars);

    final QueryRow? bestRow = await _db.customSelect(
      '''
      SELECT ti.name AS item_name, SUM(ti.qty) AS total_qty
      FROM transaction_items ti
      INNER JOIN transactions t ON t.id = ti.transaction_id
      WHERE $bestWhere
      GROUP BY ti.name
      ORDER BY total_qty DESC, ti.name ASC
      LIMIT 1
      ''',
      variables: bestVars,
    ).getSingleOrNull();

    final String? bestSellerName = bestRow?.read<String>('item_name');
    final int bestSellerQty = bestRow?.read<int>('total_qty') ?? 0;
    final String? bestSeller = bestSellerName == null
        ? null
        : '$bestSellerName ($bestSellerQty)';

    return HistoryPeriodSummary(
      nonDebtRevenue: cashRevenue + qrisRevenue,
      largestTransaction: summaryRow.read<int>('largest_txn'),
      transactionCount: summaryRow.read<int>('txn_count'),
      cashRevenue: cashRevenue,
      cashCount: summaryRow.read<int>('cash_count'),
      qrisRevenue: qrisRevenue,
      qrisCount: summaryRow.read<int>('qris_count'),
      debtSalesTotal: summaryRow.read<int>('debt_sales_total'),
      debtCount: summaryRow.read<int>('debt_count'),
      bestSeller: bestSeller,
      bestSellerName: bestSellerName,
      bestSellerQty: bestSellerQty,
    );
  }

  @override
  Future<PaginatedResult<HistoryFeedEntry>> getHistoryFeedPage({
    DateTime? startDate,
    DateTime? endDate,
    HistoryFeedFilter filter = HistoryFeedFilter.all,
    int limit = AppConstants.defaultPageSize,
    int offset = 0,
  }) async {
    final (String? startIso, String? endExclusiveIso) =
        _utcDateBounds(startDate, endDate);
    final List<Variable<Object>> variables = <Variable<Object>>[];
    final String sql;

    switch (filter) {
      case HistoryFeedFilter.transaction:
        final String where =
            _dateWhereClause('t.created_at', startIso, endExclusiveIso, variables);
        sql = '''
          SELECT
            'txn' AS entry_kind,
            t.id AS id,
            t.created_at AS created_at,
            t.total AS total,
            t.payment AS payment,
            t.change AS change_amt,
            t.item_count AS item_count,
            t.payment_type AS payment_type,
            0 AS debt_id,
            '' AS note,
            COALESCE(c.name, '') AS customer_name
          FROM transactions t
          LEFT JOIN debts d ON d.transaction_id = t.id
          LEFT JOIN customers c ON c.id = d.customer_id
          WHERE $where
          ORDER BY t.created_at DESC, t.id DESC
          LIMIT ? OFFSET ?
        ''';
      case HistoryFeedFilter.debtPayment:
        final String where =
            _dateWhereClause('dp.created_at', startIso, endExclusiveIso, variables);
        sql = '''
          SELECT
            'payment' AS entry_kind,
            dp.id AS id,
            dp.created_at AS created_at,
            dp.amount AS total,
            0 AS payment,
            0 AS change_amt,
            0 AS item_count,
            '' AS payment_type,
            dp.debt_id AS debt_id,
            dp.note AS note,
            COALESCE(c.name, '') AS customer_name
          FROM debt_payments dp
          LEFT JOIN debts d ON d.id = dp.debt_id
          LEFT JOIN customers c ON c.id = d.customer_id
          WHERE $where
          ORDER BY dp.created_at DESC, dp.id DESC
          LIMIT ? OFFSET ?
        ''';
      case HistoryFeedFilter.all:
        final String txnWhere =
            _dateWhereClause('t.created_at', startIso, endExclusiveIso, variables);
        final String payWhere =
            _dateWhereClause('dp.created_at', startIso, endExclusiveIso, variables);
        sql = '''
          SELECT * FROM (
            SELECT
              'txn' AS entry_kind,
              t.id AS id,
              t.created_at AS created_at,
              t.total AS total,
              t.payment AS payment,
              t.change AS change_amt,
              t.item_count AS item_count,
              t.payment_type AS payment_type,
              0 AS debt_id,
              '' AS note,
              COALESCE(c.name, '') AS customer_name
            FROM transactions t
            LEFT JOIN debts d ON d.transaction_id = t.id
            LEFT JOIN customers c ON c.id = d.customer_id
            WHERE $txnWhere
            UNION ALL
            SELECT
              'payment' AS entry_kind,
              dp.id AS id,
              dp.created_at AS created_at,
              dp.amount AS total,
              0 AS payment,
              0 AS change_amt,
              0 AS item_count,
              '' AS payment_type,
              dp.debt_id AS debt_id,
              dp.note AS note,
              COALESCE(c.name, '') AS customer_name
            FROM debt_payments dp
            LEFT JOIN debts d ON d.id = dp.debt_id
            LEFT JOIN customers c ON c.id = d.customer_id
            WHERE $payWhere
          )
          ORDER BY created_at DESC, entry_kind ASC, id DESC
          LIMIT ? OFFSET ?
        ''';
    }

    variables
      ..add(Variable.withInt(limit + 1))
      ..add(Variable.withInt(offset));

    final List<QueryRow> rows =
        await _db.customSelect(sql, variables: variables).get();
    final bool hasMore = rows.length > limit;
    final List<HistoryFeedEntry> items = rows.take(limit).map((QueryRow row) {
      final String kind = row.read<String>('entry_kind');
      final String rawCustomerName = row.read<String>('customer_name').trim();
      final String? customerName =
          rawCustomerName.isEmpty ? null : rawCustomerName;
      if (kind == 'txn') {
        return HistoryTransactionEntry(
          TransactionRecord(
            id: row.read<int>('id'),
            createdAt: DateTime.parse(row.read<String>('created_at')),
            total: row.read<int>('total'),
            payment: row.read<int>('payment'),
            change: row.read<int>('change_amt'),
            itemCount: row.read<int>('item_count'),
            paymentType:
                PaymentMethodType.fromString(row.read<String>('payment_type')),
            customerName: customerName,
          ),
        );
      }
      return HistoryDebtPaymentEntry(
        DebtPaymentRecord(
          id: row.read<int>('id'),
          debtId: row.read<int>('debt_id'),
          amount: row.read<int>('total'),
          note: row.read<String>('note'),
          createdAt: DateTime.parse(row.read<String>('created_at')),
          customerName: customerName,
        ),
      );
    }).toList(growable: false);

    return PaginatedResult<HistoryFeedEntry>(items: items, hasMore: hasMore);
  }

  @override
  Stream<void> watchHistoryChanges() {
    return _db
        .tableUpdates(
          TableUpdateQuery.onAllTables(
            <TableInfo<Table, dynamic>>[
              _db.transactions,
              _db.transactionItems,
              _db.debts,
              _db.debtPayments,
              _db.customers,
            ],
          ),
        )
        .map((_) {});
  }

  @override
  Future<TransactionRecord?> getTransactionById(int id) async {
    final TransactionRow? row = await (_db.select(_db.transactions)
          ..where(($TransactionsTable t) => t.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : _toTransaction(row);
  }

  @override
  Future<List<ReceiptLineItem>> getTransactionItems(int transactionId) async {
    final List<TransactionItemRow> rows =
        await (_db.select(_db.transactionItems)
              ..where(
                ($TransactionItemsTable t) =>
                    t.transactionId.equals(transactionId),
              ))
            .get();
    return rows
        .map(
          (TransactionItemRow r) => ReceiptLineItem(
            productId: r.productId,
            name: r.name,
            price: r.price,
            qty: r.qty,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<Map<int, List<ReceiptLineItem>>> getTransactionItemsBatch(
    List<int> transactionIds,
  ) async {
    if (transactionIds.isEmpty) return const <int, List<ReceiptLineItem>>{};
    final List<TransactionItemRow> rows =
        await (_db.select(_db.transactionItems)
              ..where(
                ($TransactionItemsTable t) =>
                    t.transactionId.isIn(transactionIds),
              ))
            .get();
    final Map<int, List<ReceiptLineItem>> grouped =
        <int, List<ReceiptLineItem>>{};
    for (final TransactionItemRow r in rows) {
      grouped.putIfAbsent(r.transactionId, () => <ReceiptLineItem>[]).add(
            ReceiptLineItem(
              productId: r.productId,
              name: r.name,
              price: r.price,
              qty: r.qty,
            ),
          );
    }
    return grouped;
  }

  @override
  Future<Map<int, String>> getCustomerNamesByTransactionIds(
    List<int> transactionIds,
  ) async {
    if (transactionIds.isEmpty) return const <int, String>{};
    final String placeholders =
        List<String>.filled(transactionIds.length, '?').join(', ');
    final List<QueryRow> rows = await _db
        .customSelect(
          '''
          SELECT d.transaction_id AS txn_id, c.name AS customer_name
          FROM debts d
          INNER JOIN customers c ON c.id = d.customer_id
          WHERE d.transaction_id IN ($placeholders)
          ''',
          variables: transactionIds
              .map(Variable.withInt)
              .toList(growable: false),
        )
        .get();
    return <int, String>{
      for (final QueryRow row in rows)
        row.read<int>('txn_id'): row.read<String>('customer_name'),
    };
  }

  @override
  Future<String?> getBestSellerSummary(List<int> transactionIds) async {
    if (transactionIds.isEmpty) return null;
    final List<TransactionItemRow> items =
        await (_db.select(_db.transactionItems)
              ..where(
                ($TransactionItemsTable t) =>
                    t.transactionId.isIn(transactionIds),
              ))
            .get();
    if (items.isEmpty) return null;

    final Map<String, int> counts = <String, int>{};
    for (final TransactionItemRow item in items) {
      counts[item.name] = (counts[item.name] ?? 0) + item.qty;
    }

    String? bestName;
    int maxQty = 0;
    counts.forEach((String name, int qty) {
      if (qty > maxQty) {
        maxQty = qty;
        bestName = name;
      }
    });
    return bestName == null ? null : '$bestName ($maxQty)';
  }

  @override
  Future<Result<void>> voidTransaction(int transactionId) async {
    try {
      late Result<void> outcome;
      await _db.transaction(() async {
        final TransactionRow? existing = await (_db.select(_db.transactions)
              ..where(($TransactionsTable t) => t.id.equals(transactionId)))
            .getSingleOrNull();
        if (existing == null) {
          outcome = const ErrorResult<void>(
            ValidationFailure('Transaction not found'),
          );
          return;
        }

        final String nowIso = DateTime.now().toUtc().toIso8601String();
        final String hlc = _db.nextHlc();
        final List<Map<String, dynamic>> restoredMovements =
            <Map<String, dynamic>>[];
        final List<TransactionItemRow> items =
            await (_db.select(_db.transactionItems)
                  ..where(
                    ($TransactionItemsTable t) =>
                        t.transactionId.equals(transactionId),
                  ))
                .get();

        // Restore stock for tracked catalog items and record a 'void' movement.
        for (final TransactionItemRow item in items) {
          if (item.productId.startsWith(AppConstants.customProductIdPrefix)) {
            continue;
          }
          final int? numericProductId = int.tryParse(item.productId);
          if (numericProductId == null) continue;

          final ProductRow? product = await (_db.select(_db.products)
                ..where(($ProductsTable t) => t.id.equals(numericProductId)))
              .getSingleOrNull();
          if (product == null || !product.trackStock) continue;

          final String movementSyncId = SyncIdGenerator.newId();
          final String reason = StockMovementReasonCodec.encode(
            StockMovementKind.voidRestore,
            note: AppFormatters.transactionId(transactionId),
          );

          await (_db.update(_db.products)
                ..where(($ProductsTable t) => t.id.equals(numericProductId)))
              .write(
            ProductsCompanion(stock: Value<int>(product.stock + item.qty)),
          );

          await _db.into(_db.stockMovements).insert(
                StockMovementsCompanion.insert(
                  productId: numericProductId,
                  delta: item.qty,
                  reason: reason,
                  createdAt: nowIso,
                  transactionId: Value<int?>(transactionId),
                  syncId: Value<String>(movementSyncId),
                  hlc: Value<String>(hlc),
                  originDeviceId: Value<String>(_db.localDeviceId),
                ),
              );

          if (product.syncId.isNotEmpty) {
            restoredMovements.add(<String, dynamic>{
              'syncId': movementSyncId,
              'productSyncId': product.syncId,
              'delta': item.qty,
              'reason': reason,
              'createdAt': nowIso,
            });
          }
        }

        // Clean up any linked debt records and their repayment history.
        final List<DebtRow> linkedDebts = await (_db.select(_db.debts)
              ..where(($DebtsTable t) => t.transactionId.equals(transactionId)))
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
                    t.transactionId.equals(transactionId),
              ))
            .go();
        await (_db.delete(_db.transactions)
              ..where(($TransactionsTable t) => t.id.equals(transactionId)))
            .go();

        if (existing.syncId.isNotEmpty) {
          await _db.recordLocalSyncOp(
            opType: SyncOpType.voidTxn,
            entitySyncId: existing.syncId,
            hlc: hlc,
            payload: <String, dynamic>{
              'transactionSyncId': existing.syncId,
              'restoredMovements': restoredMovements,
            },
          );
        }

        outcome = const Success<void>(null);
      });
      return outcome;
    } on Object catch (error) {
      return ErrorResult<void>(DatabaseFailure(error.toString()));
    }
  }
}
