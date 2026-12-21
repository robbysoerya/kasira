import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._db);

  final AppDatabase _db;

  String? _decodeValue(String? raw) {
    if (raw == null) return null;
    try {
      final Object? decoded = jsonDecode(raw);
      return decoded?.toString();
    } on Object {
      return raw;
    }
  }

  Future<File> _getQrisFile() async {
    final Directory dir = await getApplicationSupportDirectory();
    return File(p.join(dir.path, AppConstants.qrisImageFilename));
  }

  Future<String?> _existingQrisPath() async {
    try {
      final File file = await _getQrisFile();
      return (await file.exists()) ? file.path : null;
    } on Object {
      return null;
    }
  }

  Future<AppSettingsData> _mapRows(List<SettingRow> rows) async {
    final Map<String, String> map = <String, String>{
      for (final SettingRow r in rows) r.key: r.value,
    };

    final String? lastBackupRaw =
        _decodeValue(map[AppConstants.settingLastBackupTime]);
    final DateTime? lastBackup =
        lastBackupRaw != null ? DateTime.tryParse(lastBackupRaw) : null;
    final String? qrisPath = await _existingQrisPath();

    final String? autoPrintRaw =
        _decodeValue(map[AppConstants.settingAutoPrintReceipt]);
    final bool autoPrintReceipt =
        autoPrintRaw?.toLowerCase() == 'true' || autoPrintRaw == '1';

    return AppSettingsData(
      storeName: _decodeValue(map[AppConstants.settingStoreName]) ??
          AppConstants.defaultStoreName,
      storeAddress: _decodeValue(map[AppConstants.settingStoreAddress]) ?? '',
      storePhone: _decodeValue(map[AppConstants.settingStorePhone]) ?? '',
      receiptFooter: _decodeValue(map[AppConstants.settingReceiptFooter]) ??
          AppConstants.defaultReceiptFooter,
      unknownBarcodeAction: UnknownBarcodeAction.fromStorageString(
        _decodeValue(map[AppConstants.settingUnknownBarcodeAction]),
      ),
      autoPrintReceipt: autoPrintReceipt,
      lastBackupTime: lastBackup,
      qrisImagePath: qrisPath,
    );
  }

  Future<void> _putSetting(String key, String value) async {
    await _db.into(_db.settings).insertOnConflictUpdate(
          SettingsCompanion.insert(
            key: key,
            value: jsonEncode(value),
          ),
        );
  }

  @override
  Stream<AppSettingsData> watchSettings() {
    return _db.select(_db.settings).watch().asyncMap(_mapRows);
  }

  @override
  Future<AppSettingsData> getSettings() async {
    final List<SettingRow> rows = await _db.select(_db.settings).get();
    return _mapRows(rows);
  }

  @override
  Stream<bool> watchNeedsBackupReminder() {
    return _db
        .customSelect(
          '''
          SELECT
            (SELECT COUNT(*) FROM transactions) AS txn_count,
            (SELECT value FROM settings WHERE key = ?) AS last_backup
          ''',
          variables: <Variable<Object>>[
            Variable.withString(AppConstants.settingLastBackupTime),
          ],
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.transactions,
            _db.settings,
          },
        )
        .watchSingle()
        .map((QueryRow row) {
      final int txnCount = row.read<int>('txn_count');
      if (txnCount <= 0) return false;
      final String? raw = _decodeValue(row.readNullable<String>('last_backup'));
      if (raw == null || raw.isEmpty) return true;
      final DateTime? lastBackup = DateTime.tryParse(raw);
      if (lastBackup == null) return true;
      return DateTime.now().difference(lastBackup) >
          AppConstants.backupReminderInterval;
    });
  }

  @override
  Future<void> saveStoreInfo({
    required String name,
    required String address,
    required String phone,
  }) async {
    await _db.transaction(() async {
      await _putSetting(
        AppConstants.settingStoreName,
        name.trim().isEmpty ? AppConstants.defaultStoreName : name.trim(),
      );
      await _putSetting(AppConstants.settingStoreAddress, address.trim());
      await _putSetting(AppConstants.settingStorePhone, phone.trim());
    });
  }

  @override
  Future<void> saveReceiptFooter(String footer) async {
    await _putSetting(
      AppConstants.settingReceiptFooter,
      footer.trim().isEmpty ? AppConstants.defaultReceiptFooter : footer.trim(),
    );
  }

  @override
  Future<void> saveUnknownBarcodeAction(UnknownBarcodeAction action) async {
    await _putSetting(
      AppConstants.settingUnknownBarcodeAction,
      action.toStorageString(),
    );
  }

  @override
  Future<void> saveAutoPrintReceipt(bool enabled) async {
    await _putSetting(
      AppConstants.settingAutoPrintReceipt,
      enabled ? 'true' : 'false',
    );
  }

  @override
  Future<void> saveLastBackupTime(DateTime timestamp) async {
    await _putSetting(
      AppConstants.settingLastBackupTime,
      timestamp.toUtc().toIso8601String(),
    );
  }

  @override
  Future<String?> saveQrisImageFromPath(String sourcePath) async {
    final File dest = await _getQrisFile();
    await File(sourcePath).copy(dest.path);
    // Touch settings key so watchSettings() emits immediately.
    await _putSetting('qris_updated_at', DateTime.now().toIso8601String());
    return dest.path;
  }

  @override
  Future<void> clearQrisImage() async {
    final File dest = await _getQrisFile();
    if (await dest.exists()) {
      await dest.delete();
    }
    await _putSetting('qris_updated_at', DateTime.now().toIso8601String());
  }

  @override
  Future<void> clearAllData() async {
    await _db.clearAllTables();
    await clearQrisImage();
  }
}
