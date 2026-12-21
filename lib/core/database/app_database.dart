import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../features/lan_sync/data/services/hlc_clock.dart';
import '../../features/lan_sync/domain/entities/lan_sync_models.dart';
import 'tables/pos_tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: <Type>[
    Categories,
    Products,
    Transactions,
    TransactionItems,
    StockMovements,
    Customers,
    Debts,
    DebtPayments,
    Settings,
    HeldCarts,
    SyncOutbox,
    SyncJournal,
    SyncPeers,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  factory AppDatabase.inMemory() {
    return AppDatabase(NativeDatabase.memory());
  }

  static Future<AppDatabase> openEncrypted({
    required String encryptionKey,
    String fileName = 'pos_encrypted.sqlite',
    Directory? directory,
  }) async {
    final Directory dir = directory ?? await getApplicationDocumentsDirectory();
    final File file = File(p.join(dir.path, fileName));
    final String escapedKey = encryptionKey.replaceAll("'", "''");

    final QueryExecutor executor = NativeDatabase.createInBackground(
      file,
      setup: (rawDb) {
        rawDb.execute("PRAGMA key = '$escapedKey';");
        rawDb.execute('PRAGMA journal_mode = WAL;');
        rawDb.execute('PRAGMA synchronous = NORMAL;');
        rawDb.execute('PRAGMA foreign_keys = ON;');
      },
    );

    return AppDatabase(executor);
  }

  /// Runtime LAN sync context attached to this database instance.
  LanSyncRole syncRole = LanSyncRole.standalone;
  bool isApplyingRemoteSync = false;
  final HlcClock hlcClock = HlcClock(deviceId: 'local');

  final StreamController<void> _localSyncActivityController =
      StreamController<void>.broadcast();

  Stream<void> get localSyncActivity => _localSyncActivityController.stream;

  String get localDeviceId => hlcClock.deviceId;

  void configureSyncContext({
    required LanSyncRole role,
    required String deviceId,
  }) {
    syncRole = role;
    if (deviceId.isNotEmpty) {
      hlcClock.deviceId = deviceId;
    }
  }

  String nextHlc() => hlcClock.tick();

  /// Records a domain mutation atomically inside the caller's DB transaction:
  /// - In `standalone` mode or while applying remote sync ops: no-op.
  /// - In `host` mode: appends directly to `sync_journal` so clients can pull.
  /// - In `client` mode: appends to `sync_outbox` for push to Host.
  Future<void> recordLocalSyncOp({
    required SyncOpType opType,
    required String entitySyncId,
    required Map<String, dynamic> payload,
    String? hlc,
  }) async {
    if (isApplyingRemoteSync || syncRole == LanSyncRole.standalone) return;

    final String opId = SyncIdGenerator.newId();
    final String opHlc = (hlc != null && hlc.isNotEmpty) ? hlc : nextHlc();
    final String nowIso = DateTime.now().toUtc().toIso8601String();
    final String encodedPayload = jsonEncode(payload);

    if (syncRole == LanSyncRole.host) {
      await into(syncJournal).insert(
        SyncJournalCompanion.insert(
          opId: opId,
          opType: opType.name,
          entitySyncId: entitySyncId,
          originDeviceId: localDeviceId,
          payloadJson: encodedPayload,
          hlc: opHlc,
          receivedAt: nowIso,
        ),
        mode: InsertMode.insertOrIgnore,
      );
    } else if (syncRole == LanSyncRole.client) {
      await into(syncOutbox).insert(
        SyncOutboxCompanion.insert(
          opId: opId,
          opType: opType.name,
          entitySyncId: entitySyncId,
          originDeviceId: localDeviceId,
          payloadJson: encodedPayload,
          hlc: opHlc,
          createdAt: nowIso,
        ),
        mode: InsertMode.insertOrIgnore,
      );
    }

    if (!_localSyncActivityController.isClosed) {
      _localSyncActivityController.add(null);
    }
  }

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await _migrateV1ToV2(m);
          }
        },
      );

  Future<void> _migrateV1ToV2(Migrator m) async {
    const List<String> syncedTables = <String>[
      'categories',
      'products',
      'transactions',
      'transaction_items',
      'stock_movements',
      'customers',
      'debts',
      'debt_payments',
    ];

    // Use explicit SQL DEFAULT '' so SQLite allows ALTER TABLE ADD COLUMN
    // NOT NULL on populated v1 databases before backfilling UUIDv7 sync_ids.
    for (final String table in syncedTables) {
      await customStatement(
        "ALTER TABLE $table ADD COLUMN sync_id TEXT NOT NULL DEFAULT ''",
      );
      await customStatement(
        "ALTER TABLE $table ADD COLUMN hlc TEXT NOT NULL DEFAULT ''",
      );
      await customStatement(
        "ALTER TABLE $table ADD COLUMN origin_device_id TEXT NOT NULL DEFAULT ''",
      );
    }

    await m.createTable(syncOutbox);
    await m.createTable(syncJournal);
    await m.createTable(syncPeers);

    // Backfill unique UUIDv7 sync_id + HLC for all legacy v1 rows.
    for (final String table in syncedTables) {
      final List<QueryRow> rows = await customSelect(
        "SELECT id FROM $table WHERE sync_id IS NULL OR sync_id = ''",
      ).get();
      for (final QueryRow row in rows) {
        final int rowId = row.read<int>('id');
        await customUpdate(
          'UPDATE $table SET sync_id = ?, hlc = ?, origin_device_id = ? WHERE id = ?',
          variables: <Variable<Object>>[
            Variable.withString(SyncIdGenerator.newId()),
            Variable.withString(nextHlc()),
            Variable.withString(localDeviceId),
            Variable.withInt(rowId),
          ],
        );
      }
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_${table}_sync_id ON $table (sync_id)',
      );
    }
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_sync_outbox_acked ON sync_outbox (acked_at)',
    );
  }

  Future<void> clearAllTables() async {
    await transaction(() async {
      await delete(debtPayments).go();
      await delete(debts).go();
      await delete(customers).go();
      await delete(stockMovements).go();
      await delete(transactionItems).go();
      await delete(transactions).go();
      await delete(products).go();
      await delete(categories).go();
      await delete(settings).go();
      await delete(heldCarts).go();
      await delete(syncOutbox).go();
      await delete(syncJournal).go();
      await delete(syncPeers).go();
    });
  }

  @override
  Future<void> close() async {
    await _localSyncActivityController.close();
    return super.close();
  }
}
