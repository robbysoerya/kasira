import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../lan_sync/domain/entities/lan_sync_models.dart';
import '../../../lan_sync/domain/repositories/lan_sync_repository.dart';
import '../../domain/entities/printer_device.dart';
import '../../domain/repositories/printer_repository.dart';

part 'printer_event.dart';
part 'printer_state.dart';

class PrinterBloc extends Bloc<PrinterEvent, PrinterState> {
  PrinterBloc({
    required this._repository,
    this._lanSyncRepository,
  }) : super(const PrinterState()) {
    on<PrinterInitialized>(_onInitialized);
    on<PrinterScanRequested>(_onScanRequested);
    on<PrinterConnectRequested>(_onConnectRequested);
    on<PrinterDisconnectRequested>(_onDisconnectRequested);
    on<PrinterPaperWidthChanged>(_onPaperWidthChanged);
    on<PrinterReceiptPrintRequested>(_onPrintReceiptRequested);
    on<PrinterClosingReportPrintRequested>(_onPrintClosingReportRequested);
    on<PrinterDebtPaymentPrintRequested>(_onPrintDebtPaymentRequested);
    on<PrinterTestPrintRequested>(_onTestPrintRequested);
    on<_PrinterConnectionChanged>(_onConnectionChanged);
  }

  final PrinterRepository _repository;
  final LanSyncRepository? _lanSyncRepository;
  StreamSubscription<bool>? _connectionSub;

  void _syncHostPrinterStatus({
    required bool isConnected,
    required PrinterDevice? savedDevice,
    required PrinterPaperWidth paperWidth,
  }) {
    _lanSyncRepository?.updateHostPrinterStatus(
      HostPrinterStatus(
        isConnected: isConnected,
        printerName: savedDevice?.displayName,
        paperWidth: paperWidth,
      ),
    );
  }

  Future<void> _onInitialized(
    PrinterInitialized event,
    Emitter<PrinterState> emit,
  ) async {
    final PrinterDevice? saved = await _repository.getSavedPrinter();
    final PrinterPaperWidth paperWidth = await _repository.getPaperWidth();
    emit(state.copyWith(savedDevice: saved, paperWidth: paperWidth));

    unawaited(_connectionSub?.cancel());
    _connectionSub = _repository.watchConnectionStatus().listen(
          (bool connected) => add(_PrinterConnectionChanged(connected)),
          onError: (_) {},
        );

    final Result<PrinterDevice?> autoResult =
        await _repository.autoConnectSavedPrinter();
    autoResult.fold(
      onSuccess: (PrinterDevice? device) {
        if (device != null) {
          emit(state.copyWith(savedDevice: device, isConnected: true));
          _syncHostPrinterStatus(
            isConnected: true,
            savedDevice: device,
            paperWidth: paperWidth,
          );
        }
      },
      onFailure: (_) {},
    );
  }

  void _onConnectionChanged(
    _PrinterConnectionChanged event,
    Emitter<PrinterState> emit,
  ) {
    emit(state.copyWith(isConnected: event.isConnected));
    _syncHostPrinterStatus(
      isConnected: event.isConnected,
      savedDevice: state.savedDevice,
      paperWidth: state.paperWidth,
    );
  }

  Future<void> _onScanRequested(
    PrinterScanRequested event,
    Emitter<PrinterState> emit,
  ) async {
    emit(state.copyWith(isScanning: true, clearFailure: true));
    final Result<List<PrinterDevice>> result =
        await _repository.scanPairedPrinters();
    result.fold(
      onSuccess: (List<PrinterDevice> devices) => emit(
        state.copyWith(
          isScanning: false,
          discoveredDevices: devices,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          isScanning: false,
          failure: failure,
          feedbackType: PrinterFeedbackType.error,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onConnectRequested(
    PrinterConnectRequested event,
    Emitter<PrinterState> emit,
  ) async {
    emit(state.copyWith(isConnecting: true, clearFailure: true));
    final Result<PrinterDevice> result =
        await _repository.connect(event.device);
    result.fold(
      onSuccess: (PrinterDevice device) {
        emit(
          state.copyWith(
            isConnecting: false,
            savedDevice: device,
            isConnected: true,
            feedbackType: PrinterFeedbackType.connected,
            feedbackNonce: state.feedbackNonce + 1,
          ),
        );
        _syncHostPrinterStatus(
          isConnected: true,
          savedDevice: device,
          paperWidth: state.paperWidth,
        );
      },
      onFailure: (Failure failure) => emit(
        state.copyWith(
          isConnecting: false,
          failure: failure,
          feedbackType: PrinterFeedbackType.error,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onDisconnectRequested(
    PrinterDisconnectRequested event,
    Emitter<PrinterState> emit,
  ) async {
    await _repository.disconnect();
    emit(
      state.copyWith(
        isConnected: false,
        feedbackType: PrinterFeedbackType.disconnected,
        feedbackNonce: state.feedbackNonce + 1,
      ),
    );
    _syncHostPrinterStatus(
      isConnected: false,
      savedDevice: state.savedDevice,
      paperWidth: state.paperWidth,
    );
  }

  Future<void> _onPaperWidthChanged(
    PrinterPaperWidthChanged event,
    Emitter<PrinterState> emit,
  ) async {
    await _repository.setPaperWidth(event.paperWidth);
    emit(state.copyWith(paperWidth: event.paperWidth));
    _syncHostPrinterStatus(
      isConnected: state.isConnected,
      savedDevice: state.savedDevice,
      paperWidth: event.paperWidth,
    );
  }

  bool get _shouldRelayViaLanHost =>
      !state.isConnected &&
      _lanSyncRepository != null &&
      _lanSyncRepository.currentSnapshot.canPrintViaHost;

  Future<void> _onPrintReceiptRequested(
    PrinterReceiptPrintRequested event,
    Emitter<PrinterState> emit,
  ) async {
    emit(state.copyWith(isPrinting: true, clearFailure: true));
    final bool relayed = _shouldRelayViaLanHost;
    final Result<void> result = relayed
        ? await _lanSyncRepository!.printTransactionViaHost(
            receipt: event.receipt,
            store: event.store,
          )
        : await _repository.printTransactionReceipt(
            receipt: event.receipt,
            store: event.store,
          );
    result.fold(
      onSuccess: (_) => emit(
        state.copyWith(
          isPrinting: false,
          isConnected: relayed ? state.isConnected : true,
          feedbackType: PrinterFeedbackType.printed,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          isPrinting: false,
          failure: failure,
          feedbackType: PrinterFeedbackType.error,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onPrintClosingReportRequested(
    PrinterClosingReportPrintRequested event,
    Emitter<PrinterState> emit,
  ) async {
    emit(state.copyWith(isPrinting: true, clearFailure: true));
    final bool relayed = _shouldRelayViaLanHost;
    final Result<void> result = relayed
        ? await _lanSyncRepository!.printClosingReportViaHost(
            report: event.report,
            store: event.store,
          )
        : await _repository.printClosingReport(
            report: event.report,
            store: event.store,
          );
    result.fold(
      onSuccess: (_) => emit(
        state.copyWith(
          isPrinting: false,
          isConnected: relayed ? state.isConnected : true,
          feedbackType: PrinterFeedbackType.printed,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          isPrinting: false,
          failure: failure,
          feedbackType: PrinterFeedbackType.error,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onPrintDebtPaymentRequested(
    PrinterDebtPaymentPrintRequested event,
    Emitter<PrinterState> emit,
  ) async {
    emit(state.copyWith(isPrinting: true, clearFailure: true));
    final bool relayed = _shouldRelayViaLanHost;
    final Result<void> result = relayed
        ? await _lanSyncRepository!.printDebtPaymentViaHost(
            payment: event.payment,
            store: event.store,
          )
        : await _repository.printDebtPaymentReceipt(
            payment: event.payment,
            store: event.store,
          );
    result.fold(
      onSuccess: (_) => emit(
        state.copyWith(
          isPrinting: false,
          isConnected: relayed ? state.isConnected : true,
          feedbackType: PrinterFeedbackType.printed,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          isPrinting: false,
          failure: failure,
          feedbackType: PrinterFeedbackType.error,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onTestPrintRequested(
    PrinterTestPrintRequested event,
    Emitter<PrinterState> emit,
  ) async {
    emit(state.copyWith(isPrinting: true, clearFailure: true));
    final Result<void> result =
        await _repository.printTestPage(store: event.store);
    result.fold(
      onSuccess: (_) => emit(
        state.copyWith(
          isPrinting: false,
          feedbackType: PrinterFeedbackType.printed,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          isPrinting: false,
          failure: failure,
          feedbackType: PrinterFeedbackType.error,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _connectionSub?.cancel();
    return super.close();
  }
}
