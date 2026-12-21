import 'dart:convert';
import 'dart:isolate';

import 'package:drift/drift.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../debts/domain/entities/customer.dart';
import '../services/hlc_clock.dart';

/// Builds and installs fast **Working-Set First** LAN sync bootstrap snapshots
/// preserving every row's `sync_id`, `hlc`, and `origin_device_id` while
/// keeping local device settings (printer, LAN sync config, held carts) intact.
///
/// By default (`historyWindowDays = 30`, `includeStockMovements = false`):
/// - Transfers 100% of `categories`, `products` (with current stock),
///   `customers`, synced `settings`, and all **active (unpaid/partial) debts**
///   along with their linked transactions & payments.
/// - Includes only recent `transactions` & `transaction_items` (last 30 days)
///   and skips historical `stock_movements` (Host-only in Mode Kasir Saja),
///   keeping pairing fast (~1–2s) even for shops with years of sales.
/// - Installs on Clients using 500-row chunked `batch.insertAll` with
///   deterministic in-memory FK resolution (zero per-row isolate round-trips).
abstract final class SyncSnapshotCodec {
  static const int defaultHistoryWindowDays = 30;
  static const int _batchChunkSize = 500;

  static const Set<String> _syncedSettingKeys = <String>{
    AppConstants.settingStoreName,
    AppConstants.settingStoreAddress,
    AppConstants.settingStorePhone,
    AppConstants.settingReceiptFooter,
    AppConstants.settingUnknownBarcodeAction,
  };

  static Future<void> _insertInChunks<T extends Table, D>(
    AppDatabase db,
    TableInfo<T, D> table,
    List<Insertable<D>> rows, {
    InsertMode mode = InsertMode.insert,
  }) async {
    if (rows.isEmpty) return;
    for (int offset = 0; offset < rows.length; offset += _batchChunkSize) {
      if (offset > 0) {
        await Future<void>.delayed(Duration.zero);
      }
      final int end = (offset + _batchChunkSize < rows.length)
          ? offset + _batchChunkSize
          : rows.length;
      final List<Insertable<D>> chunk = rows.sublist(offset, end);
      await db.batch((Batch b) {
        b.insertAll(table, chunk, mode: mode);
      });
    }
  }

  /// Captures a consistent snapshot + `currentSeq` inside a single SQLite tx.
  ///
  /// Pass `historyWindowDays: null` and `includeStockMovements: true` for a
  /// full-history snapshot; defaults to a fast 30-day Working-Set bootstrap.
  static Future<Map<String, dynamic>> buildHostSnapshot(
    AppDatabase db, {
    int? historyWindowDays = defaultHistoryWindowDays,
    bool includeStockMovements = false,
    DateTime? now,
  }) async {
    final DateTime referenceNow = (now ?? DateTime.now()).toUtc();
    final DateTime? cutoffUtc = historyWindowDays == null
        ? null
        : referenceNow.subtract(Duration(days: historyWindowDays));

    final ({
      int currentSeq,
      List<CategoryRow> categories,
      List<ProductRow> products,
      List<TransactionRow> txns,
      List<TransactionItemRow> txnItems,
      List<StockMovementRow> movements,
      List<CustomerRow> customers,
      List<DebtRow> debts,
      List<DebtPaymentRow> debtPayments,
      List<SettingRow> settings,
    }) fetched = await db.transaction(() async {
      final (
        QueryRow seqRow,
        List<CategoryRow> categories,
        List<ProductRow> products,
        List<CustomerRow> customers,
        List<DebtRow> allDebts,
        List<SettingRow> settings,
      ) = await (
        db
            .customSelect(
              'SELECT COALESCE(MAX(seq), 0) AS max_seq FROM sync_journal',
            )
            .getSingle(),
        db.select(db.categories).get(),
        db.select(db.products).get(),
        db.select(db.customers).get(),
        db.select(db.debts).get(),
        db.select(db.settings).get(),
      ).wait;

      final int currentSeq = seqRow.read<int>('max_seq');

      // Active (unpaid/partial) debts are ALWAYS required regardless of age so
      // helper cashiers can collect repayments on older receivables.
      final Set<int> activeDebtTxnIds = <int>{
        for (final DebtRow d in allDebts)
          if (DebtStatus.fromDbString(d.status) != DebtStatus.paid)
            d.transactionId,
      };

      final List<TransactionRow> allTxns = await db.select(db.transactions).get();
      final List<TransactionRow> txns = cutoffUtc == null
          ? allTxns
          : allTxns.where((TransactionRow t) {
              if (activeDebtTxnIds.contains(t.id)) return true;
              final DateTime? parsed = DateTime.tryParse(t.createdAt)?.toUtc();
              return parsed == null || !parsed.isBefore(cutoffUtc);
            }).toList(growable: false);

      final Set<int> includedTxnIds = <int>{
        for (final TransactionRow t in txns) t.id,
      };

      final List<DebtRow> debts = cutoffUtc == null
          ? allDebts
          : allDebts
              .where(
                (DebtRow d) =>
                    DebtStatus.fromDbString(d.status) != DebtStatus.paid ||
                    includedTxnIds.contains(d.transactionId),
              )
              .toList(growable: false);

      final Set<int> includedDebtIds = <int>{
        for (final DebtRow d in debts) d.id,
      };

      final List<TransactionItemRow> txnItems = includedTxnIds.isEmpty
          ? const <TransactionItemRow>[]
          : (cutoffUtc == null
              ? await db.select(db.transactionItems).get()
              : await (db.select(db.transactionItems)
                    ..where(
                      ($TransactionItemsTable t) =>
                          t.transactionId.isIn(includedTxnIds),
                    ))
                  .get());

      final List<DebtPaymentRow> debtPayments = includedDebtIds.isEmpty
          ? const <DebtPaymentRow>[]
          : (cutoffUtc == null
              ? await db.select(db.debtPayments).get()
              : await (db.select(db.debtPayments)
                    ..where(
                      ($DebtPaymentsTable t) => t.debtId.isIn(includedDebtIds),
                    ))
                  .get());

      final List<StockMovementRow> movements = includeStockMovements
          ? await db.select(db.stockMovements).get()
          : const <StockMovementRow>[];

      return (
        currentSeq: currentSeq,
        categories: categories,
        products: products,
        txns: txns,
        txnItems: txnItems,
        movements: movements,
        customers: customers,
        debts: debts,
        debtPayments: debtPayments,
        settings: settings,
      );
    });

    final int totalRows = fetched.categories.length +
        fetched.products.length +
        fetched.txns.length +
        fetched.txnItems.length +
        fetched.movements.length +
        fetched.customers.length +
        fetched.debts.length +
        fetched.debtPayments.length;

    final bool isFull = cutoffUtc == null;
    final String generatedAtIso = referenceNow.toIso8601String();

    if (totalRows >= 200) {
      return _serializeHostSnapshotInIsolate(
        isFull: isFull,
        historyWindowDays: historyWindowDays,
        currentSeq: fetched.currentSeq,
        generatedAtIso: generatedAtIso,
        categories: fetched.categories,
        products: fetched.products,
        txns: fetched.txns,
        txnItems: fetched.txnItems,
        movements: fetched.movements,
        customers: fetched.customers,
        debts: fetched.debts,
        debtPayments: fetched.debtPayments,
        settings: fetched.settings,
      );
    }

    return _serializeHostSnapshot(
      isFull: isFull,
      historyWindowDays: historyWindowDays,
      currentSeq: fetched.currentSeq,
      generatedAtIso: generatedAtIso,
      categories: fetched.categories,
      products: fetched.products,
      txns: fetched.txns,
      txnItems: fetched.txnItems,
      movements: fetched.movements,
      customers: fetched.customers,
      debts: fetched.debts,
      debtPayments: fetched.debtPayments,
      settings: fetched.settings,
    );
  }

  /// Separate static entry point with zero [AppDatabase] in its lexical scope
  /// so `Isolate.run` only captures pure immutable row data.
  static Future<Map<String, dynamic>> _serializeHostSnapshotInIsolate({
    required bool isFull,
    required int? historyWindowDays,
    required int currentSeq,
    required String generatedAtIso,
    required List<CategoryRow> categories,
    required List<ProductRow> products,
    required List<TransactionRow> txns,
    required List<TransactionItemRow> txnItems,
    required List<StockMovementRow> movements,
    required List<CustomerRow> customers,
    required List<DebtRow> debts,
    required List<DebtPaymentRow> debtPayments,
    required List<SettingRow> settings,
  }) {
    return Isolate.run<Map<String, dynamic>>(
      () => _serializeHostSnapshot(
        isFull: isFull,
        historyWindowDays: historyWindowDays,
        currentSeq: currentSeq,
        generatedAtIso: generatedAtIso,
        categories: categories,
        products: products,
        txns: txns,
        txnItems: txnItems,
        movements: movements,
        customers: customers,
        debts: debts,
        debtPayments: debtPayments,
        settings: settings,
      ),
    );
  }

  /// Pure static serializer so `Isolate.run` never captures [AppDatabase].
  static Map<String, dynamic> _serializeHostSnapshot({
    required bool isFull,
    required int? historyWindowDays,
    required int currentSeq,
    required String generatedAtIso,
    required List<CategoryRow> categories,
    required List<ProductRow> products,
    required List<TransactionRow> txns,
    required List<TransactionItemRow> txnItems,
    required List<StockMovementRow> movements,
    required List<CustomerRow> customers,
    required List<DebtRow> debts,
    required List<DebtPaymentRow> debtPayments,
    required List<SettingRow> settings,
  }) {
    final Map<int, String> catSyncMap = <int, String>{
      for (final CategoryRow c in categories) c.id: c.syncId,
    };
    final Map<int, String> prodSyncMap = <int, String>{
      for (final ProductRow p in products) p.id: p.syncId,
    };
    final Map<int, String> txnSyncMap = <int, String>{
      for (final TransactionRow t in txns) t.id: t.syncId,
    };
    final Map<int, String> custSyncMap = <int, String>{
      for (final CustomerRow c in customers) c.id: c.syncId,
    };
    final Map<int, String> debtSyncMap = <int, String>{
      for (final DebtRow d in debts) d.id: d.syncId,
    };

    return <String, dynamic>{
      'version': 2,
      'bootstrapMode': isFull ? 'full' : 'working_set',
      'historyWindowDays': ?historyWindowDays,
      'currentSeq': currentSeq,
      'generatedAt': generatedAtIso,
      'categories': categories
          .map(
            (CategoryRow c) => <String, dynamic>{
              'syncId': c.syncId,
              'name': c.name,
              'hlc': c.hlc,
              'originDeviceId': c.originDeviceId,
            },
          )
          .toList(growable: false),
      'products': products
          .map(
            (ProductRow p) => <String, dynamic>{
              'syncId': p.syncId,
              'name': p.name,
              'categorySyncId':
                  p.categoryId == null ? null : catSyncMap[p.categoryId!],
              'price': p.price,
              'wholesalePrice': p.wholesalePrice,
              'stock': p.stock,
              'lowStockThreshold': p.lowStockThreshold,
              'barcode': p.barcode,
              'trackStock': p.trackStock,
              'hlc': p.hlc,
              'originDeviceId': p.originDeviceId,
            },
          )
          .toList(growable: false),
      'transactions': txns
          .map(
            (TransactionRow t) => <String, dynamic>{
              'syncId': t.syncId,
              'createdAt': t.createdAt,
              'total': t.total,
              'payment': t.payment,
              'change': t.change,
              'itemCount': t.itemCount,
              'paymentType': t.paymentType,
              'hlc': t.hlc,
              'originDeviceId': t.originDeviceId,
            },
          )
          .toList(growable: false),
      'transactionItems': txnItems
          .map(
            (TransactionItemRow i) {
              final int? numericProd = int.tryParse(i.productId);
              return <String, dynamic>{
                'syncId': i.syncId,
                'transactionSyncId': txnSyncMap[i.transactionId],
                'productSyncId':
                    numericProd == null ? null : prodSyncMap[numericProd],
                'rawProductId': i.productId,
                'name': i.name,
                'price': i.price,
                'qty': i.qty,
                'hlc': i.hlc,
                'originDeviceId': i.originDeviceId,
              };
            },
          )
          .toList(growable: false),
      'stockMovements': movements
          .map(
            (StockMovementRow m) => <String, dynamic>{
              'syncId': m.syncId,
              'productSyncId': prodSyncMap[m.productId],
              'delta': m.delta,
              'reason': m.reason,
              'createdAt': m.createdAt,
              'transactionSyncId': m.transactionId == null
                  ? null
                  : txnSyncMap[m.transactionId!],
              'hlc': m.hlc,
              'originDeviceId': m.originDeviceId,
            },
          )
          .toList(growable: false),
      'customers': customers
          .map(
            (CustomerRow c) => <String, dynamic>{
              'syncId': c.syncId,
              'name': c.name,
              'phone': c.phone,
              'hlc': c.hlc,
              'originDeviceId': c.originDeviceId,
            },
          )
          .toList(growable: false),
      'debts': debts
          .map(
            (DebtRow d) => <String, dynamic>{
              'syncId': d.syncId,
              'customerSyncId': custSyncMap[d.customerId],
              'transactionSyncId': txnSyncMap[d.transactionId],
              'amount': d.amount,
              'paidAmount': d.paidAmount,
              'status': d.status,
              'createdAt': d.createdAt,
              'hlc': d.hlc,
              'originDeviceId': d.originDeviceId,
            },
          )
          .toList(growable: false),
      'debtPayments': debtPayments
          .map(
            (DebtPaymentRow dp) => <String, dynamic>{
              'syncId': dp.syncId,
              'debtSyncId': debtSyncMap[dp.debtId],
              'amount': dp.amount,
              'note': dp.note,
              'createdAt': dp.createdAt,
              'hlc': dp.hlc,
              'originDeviceId': dp.originDeviceId,
            },
          )
          .toList(growable: false),
      'settings': settings
          .where((SettingRow s) => _syncedSettingKeys.contains(s.key))
          .map(
            (SettingRow s) => <String, dynamic>{
              'key': s.key,
              'value': s.value,
            },
          )
          .toList(growable: false),
    };
  }

  /// Atomically replaces business tables on a Client with Host's snapshot
  /// using chunked `batch.insertAll` and returns Host's `currentSeq` cursor.
  static Future<int> installClientSnapshot(
    AppDatabase db,
    Map<String, dynamic> snapshot,
  ) async {
    final int currentSeq = (snapshot['currentSeq'] as num?)?.toInt() ?? 0;

    // Assign deterministic local IDs 1..N in memory so all foreign keys resolve
    // in O(N) and every table bulk-inserts in 500-row chunks without per-row RPCs.
    final Map<String, int> catIdBySync = <String, int>{};
    final List<CategoriesCompanion> catCompanions = <CategoriesCompanion>[];
    int nextId = 1;
    for (final Map<String, dynamic> row
        in ((snapshot['categories'] as List<dynamic>?) ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()) {
      final String syncId = '${row['syncId'] ?? SyncIdGenerator.newId()}';
      final int localId = nextId++;
      catIdBySync[syncId] = localId;
      catCompanions.add(
        CategoriesCompanion(
          id: Value<int>(localId),
          name: Value<String>('${row['name'] ?? ''}'.trim().toLowerCase()),
          syncId: Value<String>(syncId),
          hlc: Value<String>('${row['hlc'] ?? ''}'),
          originDeviceId: Value<String>('${row['originDeviceId'] ?? ''}'),
        ),
      );
    }

    final Map<String, int> prodIdBySync = <String, int>{};
    final List<ProductsCompanion> prodCompanions = <ProductsCompanion>[];
    nextId = 1;
    for (final Map<String, dynamic> row
        in ((snapshot['products'] as List<dynamic>?) ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()) {
      final String syncId = '${row['syncId'] ?? SyncIdGenerator.newId()}';
      final int localId = nextId++;
      prodIdBySync[syncId] = localId;
      final String? catSync = row['categorySyncId'] as String?;
      final int price = (row['price'] as num?)?.toInt() ?? 0;
      final int wholesale = (row['wholesalePrice'] as num?)?.toInt() ?? price;
      prodCompanions.add(
        ProductsCompanion(
          id: Value<int>(localId),
          name: Value<String>('${row['name'] ?? ''}'),
          categoryId: Value<int?>(catSync == null ? null : catIdBySync[catSync]),
          price: Value<int>(price),
          wholesalePrice: Value<int>(wholesale),
          stock: Value<int>((row['stock'] as num?)?.toInt() ?? 0),
          lowStockThreshold: Value<int>(
            (row['lowStockThreshold'] as num?)?.toInt() ?? 0,
          ),
          barcode: Value<String?>(row['barcode'] as String?),
          trackStock: Value<bool>((row['trackStock'] as bool?) ?? false),
          syncId: Value<String>(syncId),
          hlc: Value<String>('${row['hlc'] ?? ''}'),
          originDeviceId: Value<String>('${row['originDeviceId'] ?? ''}'),
        ),
      );
    }

    final Map<String, int> txnIdBySync = <String, int>{};
    final List<TransactionsCompanion> txnCompanions = <TransactionsCompanion>[];
    nextId = 1;
    for (final Map<String, dynamic> row
        in ((snapshot['transactions'] as List<dynamic>?) ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()) {
      final String syncId = '${row['syncId'] ?? SyncIdGenerator.newId()}';
      final int localId = nextId++;
      txnIdBySync[syncId] = localId;
      txnCompanions.add(
        TransactionsCompanion(
          id: Value<int>(localId),
          createdAt: Value<String>('${row['createdAt'] ?? ''}'),
          total: Value<int>((row['total'] as num?)?.toInt() ?? 0),
          payment: Value<int>((row['payment'] as num?)?.toInt() ?? 0),
          change: Value<int>((row['change'] as num?)?.toInt() ?? 0),
          itemCount: Value<int>((row['itemCount'] as num?)?.toInt() ?? 0),
          paymentType: Value<String>('${row['paymentType'] ?? 'cash'}'),
          syncId: Value<String>(syncId),
          hlc: Value<String>('${row['hlc'] ?? ''}'),
          originDeviceId: Value<String>('${row['originDeviceId'] ?? ''}'),
        ),
      );
    }

    final List<TransactionItemsCompanion> txnItemCompanions =
        <TransactionItemsCompanion>[];
    for (final Map<String, dynamic> row
        in ((snapshot['transactionItems'] as List<dynamic>?) ??
                const <dynamic>[])
            .whereType<Map<String, dynamic>>()) {
      final String? txnSync = row['transactionSyncId'] as String?;
      final int? localTxnId = txnSync == null ? null : txnIdBySync[txnSync];
      if (localTxnId == null) continue;
      final String? prodSync = row['productSyncId'] as String?;
      final String resolvedProdId =
          (prodSync != null && prodIdBySync.containsKey(prodSync))
              ? prodIdBySync[prodSync]!.toString()
              : '${row['rawProductId'] ?? ''}';
      txnItemCompanions.add(
        TransactionItemsCompanion.insert(
          transactionId: localTxnId,
          productId: resolvedProdId,
          name: '${row['name'] ?? ''}',
          price: (row['price'] as num?)?.toInt() ?? 0,
          qty: (row['qty'] as num?)?.toInt() ?? 1,
          syncId: Value<String>('${row['syncId'] ?? SyncIdGenerator.newId()}'),
          hlc: Value<String>('${row['hlc'] ?? ''}'),
          originDeviceId: Value<String>('${row['originDeviceId'] ?? ''}'),
        ),
      );
    }

    final List<StockMovementsCompanion> movementCompanions =
        <StockMovementsCompanion>[];
    for (final Map<String, dynamic> row
        in ((snapshot['stockMovements'] as List<dynamic>?) ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()) {
      final String? prodSync = row['productSyncId'] as String?;
      final int? localProdId = prodSync == null ? null : prodIdBySync[prodSync];
      if (localProdId == null) continue;
      final String? txnSync = row['transactionSyncId'] as String?;
      movementCompanions.add(
        StockMovementsCompanion.insert(
          productId: localProdId,
          delta: (row['delta'] as num?)?.toInt() ?? 0,
          reason: '${row['reason'] ?? 'manual'}',
          createdAt: '${row['createdAt'] ?? ''}',
          transactionId: Value<int?>(
            txnSync == null ? null : txnIdBySync[txnSync],
          ),
          syncId: Value<String>('${row['syncId'] ?? SyncIdGenerator.newId()}'),
          hlc: Value<String>('${row['hlc'] ?? ''}'),
          originDeviceId: Value<String>('${row['originDeviceId'] ?? ''}'),
        ),
      );
    }

    final Map<String, int> custIdBySync = <String, int>{};
    final List<CustomersCompanion> custCompanions = <CustomersCompanion>[];
    nextId = 1;
    for (final Map<String, dynamic> row
        in ((snapshot['customers'] as List<dynamic>?) ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()) {
      final String syncId = '${row['syncId'] ?? SyncIdGenerator.newId()}';
      final int localId = nextId++;
      custIdBySync[syncId] = localId;
      custCompanions.add(
        CustomersCompanion(
          id: Value<int>(localId),
          name: Value<String>('${row['name'] ?? ''}'),
          phone: Value<String>('${row['phone'] ?? ''}'),
          syncId: Value<String>(syncId),
          hlc: Value<String>('${row['hlc'] ?? ''}'),
          originDeviceId: Value<String>('${row['originDeviceId'] ?? ''}'),
        ),
      );
    }

    final Map<String, int> debtIdBySync = <String, int>{};
    final List<DebtsCompanion> debtCompanions = <DebtsCompanion>[];
    nextId = 1;
    for (final Map<String, dynamic> row
        in ((snapshot['debts'] as List<dynamic>?) ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()) {
      final String syncId = '${row['syncId'] ?? SyncIdGenerator.newId()}';
      final String? custSync = row['customerSyncId'] as String?;
      final String? txnSync = row['transactionSyncId'] as String?;
      final int? localCustId = custSync == null ? null : custIdBySync[custSync];
      final int? localTxnId = txnSync == null ? null : txnIdBySync[txnSync];
      if (localCustId == null || localTxnId == null) continue;
      final int localId = nextId++;
      debtIdBySync[syncId] = localId;
      final DebtStatus normalized =
          DebtStatus.fromDbString('${row['status'] ?? 'pending'}');
      debtCompanions.add(
        DebtsCompanion(
          id: Value<int>(localId),
          customerId: Value<int>(localCustId),
          transactionId: Value<int>(localTxnId),
          amount: Value<int>((row['amount'] as num?)?.toInt() ?? 0),
          paidAmount: Value<int>((row['paidAmount'] as num?)?.toInt() ?? 0),
          status: Value<String>(normalized.name),
          createdAt: Value<String>('${row['createdAt'] ?? ''}'),
          syncId: Value<String>(syncId),
          hlc: Value<String>('${row['hlc'] ?? ''}'),
          originDeviceId: Value<String>('${row['originDeviceId'] ?? ''}'),
        ),
      );
    }

    final List<DebtPaymentsCompanion> debtPaymentCompanions =
        <DebtPaymentsCompanion>[];
    for (final Map<String, dynamic> row
        in ((snapshot['debtPayments'] as List<dynamic>?) ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()) {
      final String? debtSync = row['debtSyncId'] as String?;
      final int? localDebtId = debtSync == null ? null : debtIdBySync[debtSync];
      if (localDebtId == null) continue;
      debtPaymentCompanions.add(
        DebtPaymentsCompanion.insert(
          debtId: localDebtId,
          amount: (row['amount'] as num?)?.toInt() ?? 0,
          note: Value<String>('${row['note'] ?? ''}'),
          createdAt: '${row['createdAt'] ?? ''}',
          syncId: Value<String>('${row['syncId'] ?? SyncIdGenerator.newId()}'),
          hlc: Value<String>('${row['hlc'] ?? ''}'),
          originDeviceId: Value<String>('${row['originDeviceId'] ?? ''}'),
        ),
      );
    }

    final List<SettingsCompanion> settingCompanions = <SettingsCompanion>[];
    for (final Map<String, dynamic> row
        in ((snapshot['settings'] as List<dynamic>?) ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()) {
      final String key = '${row['key'] ?? ''}';
      if (!_syncedSettingKeys.contains(key)) continue;
      final String rawVal = '${row['value'] ?? ''}';
      String encoded = rawVal;
      try {
        jsonDecode(rawVal);
      } on Object {
        encoded = jsonEncode(rawVal);
      }
      settingCompanions.add(
        SettingsCompanion.insert(key: key, value: encoded),
      );
    }

    await db.transaction(() async {
      db.isApplyingRemoteSync = true;
      try {
        await db.delete(db.debtPayments).go();
        await db.delete(db.debts).go();
        await db.delete(db.customers).go();
        await db.delete(db.stockMovements).go();
        await db.delete(db.transactionItems).go();
        await db.delete(db.transactions).go();
        await db.delete(db.products).go();
        await db.delete(db.categories).go();

        await _insertInChunks(db, db.categories, catCompanions);
        await _insertInChunks(db, db.products, prodCompanions);
        await _insertInChunks(db, db.transactions, txnCompanions);
        await _insertInChunks(db, db.transactionItems, txnItemCompanions);
        await _insertInChunks(db, db.stockMovements, movementCompanions);
        await _insertInChunks(db, db.customers, custCompanions);
        await _insertInChunks(db, db.debts, debtCompanions);
        await _insertInChunks(db, db.debtPayments, debtPaymentCompanions);
        await _insertInChunks(
          db,
          db.settings,
          settingCompanions,
          mode: InsertMode.insertOrReplace,
        );
      } finally {
        db.isApplyingRemoteSync = false;
      }
    });

    return currentSeq;
  }
}
