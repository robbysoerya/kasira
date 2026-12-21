part of 'printer_bloc.dart';

enum PrinterFeedbackType { none, connected, disconnected, printed, error }

class PrinterState extends Equatable {
  const PrinterState({
    this.savedDevice,
    this.discoveredDevices = const <PrinterDevice>[],
    this.paperWidth = PrinterPaperWidth.mm58,
    this.isConnected = false,
    this.isScanning = false,
    this.isConnecting = false,
    this.isPrinting = false,
    this.feedbackType = PrinterFeedbackType.none,
    this.failure,
    this.feedbackNonce = 0,
  });

  final PrinterDevice? savedDevice;
  final List<PrinterDevice> discoveredDevices;
  final PrinterPaperWidth paperWidth;
  final bool isConnected;
  final bool isScanning;
  final bool isConnecting;
  final bool isPrinting;
  final PrinterFeedbackType feedbackType;
  final Failure? failure;
  final int feedbackNonce;

  PrinterState copyWith({
    PrinterDevice? savedDevice,
    List<PrinterDevice>? discoveredDevices,
    PrinterPaperWidth? paperWidth,
    bool? isConnected,
    bool? isScanning,
    bool? isConnecting,
    bool? isPrinting,
    PrinterFeedbackType? feedbackType,
    Failure? failure,
    bool clearFailure = false,
    int? feedbackNonce,
  }) {
    return PrinterState(
      savedDevice: savedDevice ?? this.savedDevice,
      discoveredDevices: discoveredDevices ?? this.discoveredDevices,
      paperWidth: paperWidth ?? this.paperWidth,
      isConnected: isConnected ?? this.isConnected,
      isScanning: isScanning ?? this.isScanning,
      isConnecting: isConnecting ?? this.isConnecting,
      isPrinting: isPrinting ?? this.isPrinting,
      feedbackType: feedbackType ?? this.feedbackType,
      failure: clearFailure ? null : (failure ?? this.failure),
      feedbackNonce: feedbackNonce ?? this.feedbackNonce,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        savedDevice,
        discoveredDevices,
        paperWidth,
        isConnected,
        isScanning,
        isConnecting,
        isPrinting,
        feedbackType,
        failure,
        feedbackNonce,
      ];
}
