abstract final class AppConstants {
  static const int defaultPageSize = 25;
  static const Duration searchDebounceDuration = Duration(milliseconds: 300);
  static const Duration barcodeDebounceDuration = Duration(milliseconds: 500);
  static const Duration backupReminderInterval = Duration(days: 7);
  static const int maxPaymentInputDigits = 10;

  // Settings table keys (compatible with Web POS settings keys)
  static const String settingStoreName = 'storeName';
  static const String settingStoreAddress = 'storeAddress';
  static const String settingStorePhone = 'storePhone';
  static const String settingReceiptFooter = 'receiptFooter';
  static const String settingUnknownBarcodeAction = 'unknownBarcodeAction';
  static const String settingLastBackupTime = 'lastBackupTime';
  static const String settingPrinterId = 'bt_printer_id';
  static const String settingPrinterName = 'bt_printer_name';
  static const String settingPaperWidth = 'printer_paper_width';
  static const String settingAutoPrintReceipt = 'auto_print_receipt';

  static const String defaultStoreName = 'My Store';
  static const String defaultReceiptFooter = 'Terima kasih!';
  static const String unknownBarcodePromptCreate = 'prompt_create';
  static const String unknownBarcodeReject = 'reject';
  static const String customProductIdPrefix = 'custom_';
  static const String qrisImageFilename = 'qris_code.png';

  // Google Drive AppData scope
  static const List<String> googleDriveScopes = <String>[
    'https://www.googleapis.com/auth/drive.appdata',
  ];
}
