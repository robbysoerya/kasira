import '../../../../core/error/result.dart';
import '../entities/printer_device.dart';

abstract interface class PrinterRepository {
  Stream<bool> watchConnectionStatus();
  Future<PrinterDevice?> getSavedPrinter();
  Future<PrinterPaperWidth> getPaperWidth();
  Future<void> setPaperWidth(PrinterPaperWidth width);
  Future<Result<List<PrinterDevice>>> scanPairedPrinters();
  Future<Result<PrinterDevice>> connect(PrinterDevice device);
  Future<Result<PrinterDevice?>> autoConnectSavedPrinter();
  Future<Result<void>> disconnect();
  Future<Result<void>> printTransactionReceipt({
    required ReceiptData receipt,
    required StoreProfile store,
  });
  Future<Result<void>> printClosingReport({
    required ClosingReportData report,
    required StoreProfile store,
  });
  Future<Result<void>> printDebtPaymentReceipt({
    required DebtPaymentReceiptData payment,
    required StoreProfile store,
  });
  Future<Result<void>> printTestPage({required StoreProfile store});
}
