import '../entities/app_settings.dart';

abstract interface class SettingsRepository {
  Stream<AppSettingsData> watchSettings();
  Future<AppSettingsData> getSettings();
  Stream<bool> watchNeedsBackupReminder();
  Future<void> saveStoreInfo({
    required String name,
    required String address,
    required String phone,
  });
  Future<void> saveReceiptFooter(String footer);
  Future<void> saveUnknownBarcodeAction(UnknownBarcodeAction action);
  Future<void> saveAutoPrintReceipt(bool enabled);
  Future<void> saveLastBackupTime(DateTime timestamp);
  Future<String?> saveQrisImageFromPath(String sourcePath);
  Future<void> clearQrisImage();
  Future<void> clearAllData();
}
