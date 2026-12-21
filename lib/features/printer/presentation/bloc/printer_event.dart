part of 'printer_bloc.dart';

sealed class PrinterEvent extends Equatable {
  const PrinterEvent();

  @override
  List<Object?> get props => <Object?>[];
}

final class PrinterInitialized extends PrinterEvent {
  const PrinterInitialized();
}

final class PrinterScanRequested extends PrinterEvent {
  const PrinterScanRequested();
}

final class PrinterConnectRequested extends PrinterEvent {
  const PrinterConnectRequested(this.device);

  final PrinterDevice device;

  @override
  List<Object?> get props => <Object?>[device];
}

final class PrinterDisconnectRequested extends PrinterEvent {
  const PrinterDisconnectRequested();
}

final class PrinterPaperWidthChanged extends PrinterEvent {
  const PrinterPaperWidthChanged(this.paperWidth);

  final PrinterPaperWidth paperWidth;

  @override
  List<Object?> get props => <Object?>[paperWidth];
}

final class PrinterReceiptPrintRequested extends PrinterEvent {
  const PrinterReceiptPrintRequested({
    required this.receipt,
    required this.store,
  });

  final ReceiptData receipt;
  final StoreProfile store;

  @override
  List<Object?> get props => <Object?>[receipt, store];
}

final class PrinterClosingReportPrintRequested extends PrinterEvent {
  const PrinterClosingReportPrintRequested({
    required this.report,
    required this.store,
  });

  final ClosingReportData report;
  final StoreProfile store;

  @override
  List<Object?> get props => <Object?>[report, store];
}

final class PrinterDebtPaymentPrintRequested extends PrinterEvent {
  const PrinterDebtPaymentPrintRequested({
    required this.payment,
    required this.store,
  });

  final DebtPaymentReceiptData payment;
  final StoreProfile store;

  @override
  List<Object?> get props => <Object?>[payment, store];
}

final class PrinterTestPrintRequested extends PrinterEvent {
  const PrinterTestPrintRequested(this.store);

  final StoreProfile store;

  @override
  List<Object?> get props => <Object?>[store];
}

final class _PrinterConnectionChanged extends PrinterEvent {
  const _PrinterConnectionChanged(this.isConnected);

  final bool isConnected;

  @override
  List<Object?> get props => <Object?>[isConnected];
}
