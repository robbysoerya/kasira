import 'package:drift/drift.dart';

import '../../../features/lan_sync/data/services/hlc_clock.dart';

@TableIndex(name: 'idx_categories_sync_id', columns: <Symbol>{#syncId})
@DataClassName('CategoryRow')
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().unique()();
  TextColumn get syncId => text().clientDefault(SyncIdGenerator.newId)();
  TextColumn get hlc => text().withDefault(const Constant<String>(''))();
  TextColumn get originDeviceId =>
      text().withDefault(const Constant<String>(''))();
}

@TableIndex(name: 'idx_products_name', columns: <Symbol>{#name})
@TableIndex(name: 'idx_products_category', columns: <Symbol>{#categoryId})
@TableIndex(name: 'idx_products_barcode', columns: <Symbol>{#barcode})
@TableIndex(name: 'idx_products_sync_id', columns: <Symbol>{#syncId})
@DataClassName('ProductRow')
class Products extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get categoryId => integer().nullable()();
  IntColumn get price => integer()();
  IntColumn get wholesalePrice => integer()();
  IntColumn get stock => integer().withDefault(const Constant<int>(0))();
  IntColumn get lowStockThreshold =>
      integer().withDefault(const Constant<int>(0))();
  TextColumn get barcode => text().nullable()();
  BoolColumn get trackStock =>
      boolean().withDefault(const Constant<bool>(false))();
  TextColumn get syncId => text().clientDefault(SyncIdGenerator.newId)();
  TextColumn get hlc => text().withDefault(const Constant<String>(''))();
  TextColumn get originDeviceId =>
      text().withDefault(const Constant<String>(''))();
}

@TableIndex(name: 'idx_transactions_created', columns: <Symbol>{#createdAt})
@TableIndex(name: 'idx_transactions_type', columns: <Symbol>{#paymentType})
@TableIndex(name: 'idx_transactions_sync_id', columns: <Symbol>{#syncId})
@DataClassName('TransactionRow')
class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get createdAt => text()();
  IntColumn get total => integer()();
  IntColumn get payment => integer()();
  IntColumn get change => integer()();
  IntColumn get itemCount => integer()();
  TextColumn get paymentType => text()();
  TextColumn get syncId => text().clientDefault(SyncIdGenerator.newId)();
  TextColumn get hlc => text().withDefault(const Constant<String>(''))();
  TextColumn get originDeviceId =>
      text().withDefault(const Constant<String>(''))();
}

@TableIndex(name: 'idx_txn_items_txn', columns: <Symbol>{#transactionId})
@TableIndex(name: 'idx_txn_items_sync_id', columns: <Symbol>{#syncId})
@DataClassName('TransactionItemRow')
class TransactionItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get transactionId => integer()();
  TextColumn get productId => text()();
  TextColumn get name => text()();
  IntColumn get price => integer()();
  IntColumn get qty => integer()();
  TextColumn get syncId => text().clientDefault(SyncIdGenerator.newId)();
  TextColumn get hlc => text().withDefault(const Constant<String>(''))();
  TextColumn get originDeviceId =>
      text().withDefault(const Constant<String>(''))();
}

@TableIndex(name: 'idx_stock_movements_product', columns: <Symbol>{#productId})
@TableIndex(name: 'idx_stock_movements_sync_id', columns: <Symbol>{#syncId})
@DataClassName('StockMovementRow')
class StockMovements extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get productId => integer()();
  IntColumn get delta => integer()();
  TextColumn get reason => text()();
  TextColumn get createdAt => text()();
  IntColumn get transactionId => integer().nullable()();
  TextColumn get syncId => text().clientDefault(SyncIdGenerator.newId)();
  TextColumn get hlc => text().withDefault(const Constant<String>(''))();
  TextColumn get originDeviceId =>
      text().withDefault(const Constant<String>(''))();
}

@TableIndex(name: 'idx_customers_name', columns: <Symbol>{#name})
@TableIndex(name: 'idx_customers_sync_id', columns: <Symbol>{#syncId})
@DataClassName('CustomerRow')
class Customers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get phone => text().withDefault(const Constant<String>(''))();
  TextColumn get syncId => text().clientDefault(SyncIdGenerator.newId)();
  TextColumn get hlc => text().withDefault(const Constant<String>(''))();
  TextColumn get originDeviceId =>
      text().withDefault(const Constant<String>(''))();
}

@TableIndex(name: 'idx_debts_customer', columns: <Symbol>{#customerId})
@TableIndex(name: 'idx_debts_txn', columns: <Symbol>{#transactionId})
@TableIndex(name: 'idx_debts_status', columns: <Symbol>{#status})
@TableIndex(name: 'idx_debts_created', columns: <Symbol>{#createdAt})
@TableIndex(name: 'idx_debts_sync_id', columns: <Symbol>{#syncId})
@DataClassName('DebtRow')
class Debts extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get customerId => integer()();
  IntColumn get transactionId => integer()();
  IntColumn get amount => integer()();
  IntColumn get paidAmount => integer().withDefault(const Constant<int>(0))();
  TextColumn get status => text()();
  TextColumn get createdAt => text()();
  TextColumn get syncId => text().clientDefault(SyncIdGenerator.newId)();
  TextColumn get hlc => text().withDefault(const Constant<String>(''))();
  TextColumn get originDeviceId =>
      text().withDefault(const Constant<String>(''))();
}

@TableIndex(name: 'idx_debt_payments_debt', columns: <Symbol>{#debtId})
@TableIndex(name: 'idx_debt_payments_created', columns: <Symbol>{#createdAt})
@TableIndex(name: 'idx_debt_payments_sync_id', columns: <Symbol>{#syncId})
@DataClassName('DebtPaymentRow')
class DebtPayments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get debtId => integer()();
  IntColumn get amount => integer()();
  TextColumn get note => text().withDefault(const Constant<String>(''))();
  TextColumn get createdAt => text()();
  TextColumn get syncId => text().clientDefault(SyncIdGenerator.newId)();
  TextColumn get hlc => text().withDefault(const Constant<String>(''))();
  TextColumn get originDeviceId =>
      text().withDefault(const Constant<String>(''))();
}

@DataClassName('SettingRow')
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{key};
}

@DataClassName('HeldCartRow')
class HeldCarts extends Table {
  TextColumn get id => text()();
  TextColumn get note => text()();
  BoolColumn get isWholesale =>
      boolean().withDefault(const Constant<bool>(false))();
  TextColumn get itemsJson => text()();
  TextColumn get createdAt => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Pending offline mutations waiting to be pushed from a Client to the Host.
@TableIndex(name: 'idx_sync_outbox_acked', columns: <Symbol>{#ackedAt})
@DataClassName('SyncOutboxRow')
class SyncOutbox extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get opId => text().unique()();
  TextColumn get opType => text()();
  TextColumn get entitySyncId => text()();
  TextColumn get originDeviceId => text()();
  TextColumn get payloadJson => text()();
  TextColumn get hlc => text()();
  TextColumn get createdAt => text()();
  TextColumn get ackedAt => text().nullable()();
}

/// Canonical ordered operation log maintained on the Host (`Kasir Utama`).
@DataClassName('SyncJournalRow')
class SyncJournal extends Table {
  IntColumn get seq => integer().autoIncrement()();
  TextColumn get opId => text().unique()();
  TextColumn get opType => text()();
  TextColumn get entitySyncId => text()();
  TextColumn get originDeviceId => text()();
  TextColumn get payloadJson => text()();
  TextColumn get hlc => text()();
  TextColumn get receivedAt => text()();
}

/// Paired client devices registered on the Host (`Kasir Utama`).
@DataClassName('SyncPeerRow')
class SyncPeers extends Table {
  TextColumn get deviceId => text()();
  TextColumn get deviceName => text()();
  TextColumn get peerToken => text()();
  TextColumn get pairedAt => text()();
  TextColumn get lastSeenAt => text().nullable()();
  IntColumn get lastPulledSeq =>
      integer().withDefault(const Constant<int>(0))();
  BoolColumn get isRevoked =>
      boolean().withDefault(const Constant<bool>(false))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{deviceId};
}
