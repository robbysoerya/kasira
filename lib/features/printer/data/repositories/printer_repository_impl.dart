import 'dart:convert';

import 'package:easy_thermal_printer/easy_thermal_printer.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/printer_device.dart';
import '../../domain/repositories/printer_repository.dart';
import '../mappers/receipt_builder_mapper.dart';

class PrinterRepositoryImpl implements PrinterRepository {
  PrinterRepositoryImpl({
    required this._db,
    EasyThermalPrinter? printer,
  })  : _printer = printer ?? EasyThermalPrinter.instance;

  final AppDatabase _db;
  final EasyThermalPrinter _printer;
  String? _connectedDeviceId;

  Future<String?> _readSetting(String key) async {
    final SettingRow? row = await (_db.select(_db.settings)
          ..where(($SettingsTable t) => t.key.equals(key)))
        .getSingleOrNull();
    if (row == null) return null;
    try {
      final Object? decoded = jsonDecode(row.value);
      return decoded?.toString();
    } on Object {
      return row.value;
    }
  }

  Future<void> _writeSetting(String key, String value) async {
    await _db.into(_db.settings).insertOnConflictUpdate(
          SettingsCompanion.insert(
            key: key,
            value: jsonEncode(value),
          ),
        );
  }

  @override
  Stream<bool> watchConnectionStatus() {
    return _printer.connectionEvents.map((FluetoothConnectionEvent event) {
      if (event.state == FluetoothConnectionState.connected) {
        _connectedDeviceId = event.device.id;
        return true;
      }
      if (event.state == FluetoothConnectionState.disconnected &&
          event.device.id == _connectedDeviceId) {
        _connectedDeviceId = null;
        return false;
      }
      return _connectedDeviceId != null;
    });
  }

  @override
  Future<PrinterDevice?> getSavedPrinter() async {
    final String? id = await _readSetting(AppConstants.settingPrinterId);
    final String? name = await _readSetting(AppConstants.settingPrinterName);
    if (id == null || id.isEmpty) return null;
    return PrinterDevice(id: id, name: name ?? id);
  }

  @override
  Future<PrinterPaperWidth> getPaperWidth() async {
    final String? raw = await _readSetting(AppConstants.settingPaperWidth);
    return PrinterPaperWidth.fromString(raw);
  }

  @override
  Future<void> setPaperWidth(PrinterPaperWidth width) async {
    _printer.setPaperSize(ReceiptBuilderMapper.toPaperSize(width));
    await _writeSetting(AppConstants.settingPaperWidth, width.name);
  }

  @override
  Future<Result<List<PrinterDevice>>> scanPairedPrinters() async {
    try {
      final bool granted = await _printer.requestPermissions();
      if (!granted) {
        return const ErrorResult<List<PrinterDevice>>(
          BluetoothPermissionFailure(),
        );
      }
      final bool available = await _printer.isAvailable;
      if (!available) {
        return const ErrorResult<List<PrinterDevice>>(
          BluetoothUnavailableFailure(),
        );
      }

      final List<FluetoothDevice> devices = await _printer.scan();
      final List<PrinterDevice> mapped = devices
          .map((FluetoothDevice d) => PrinterDevice(id: d.id, name: d.name))
          .toList(growable: false);
      return Success<List<PrinterDevice>>(mapped);
    } on Object catch (error) {
      return ErrorResult<List<PrinterDevice>>(PrinterFailure(error.toString()));
    }
  }

  @override
  Future<Result<PrinterDevice>> connect(PrinterDevice device) async {
    try {
      final bool granted = await _printer.requestPermissions();
      if (!granted) {
        return const ErrorResult<PrinterDevice>(BluetoothPermissionFailure());
      }

      final ConnectionStatus status = await _printer.connect(
        FluetoothDevice(id: device.id, name: device.name),
      );

      switch (status) {
        case ConnectionStatus.connected:
          _connectedDeviceId = device.id;
          await _writeSetting(AppConstants.settingPrinterId, device.id);
          await _writeSetting(
            AppConstants.settingPrinterName,
            device.displayName,
          );
          return Success<PrinterDevice>(device);
        case ConnectionStatus.permissionDenied:
          return const ErrorResult<PrinterDevice>(BluetoothPermissionFailure());
        case ConnectionStatus.bluetoothUnavailable:
          return const ErrorResult<PrinterDevice>(
            BluetoothUnavailableFailure(),
          );
        case ConnectionStatus.timeout:
        case ConnectionStatus.deviceNotFound:
        case ConnectionStatus.disconnected:
        case ConnectionStatus.failed:
          return ErrorResult<PrinterDevice>(
            PrinterFailure('Failed to connect printer (${status.name})'),
          );
      }
    } on Object catch (error) {
      return ErrorResult<PrinterDevice>(PrinterFailure(error.toString()));
    }
  }

  @override
  Future<Result<PrinterDevice?>> autoConnectSavedPrinter() async {
    final PrinterDevice? saved = await getSavedPrinter();
    if (saved == null) return const Success<PrinterDevice?>(null);

    try {
      final bool hasPerms = await _printer.hasPermissions();
      if (!hasPerms) return const Success<PrinterDevice?>(null);
      final bool available = await _printer.isAvailable;
      if (!available) return const Success<PrinterDevice?>(null);

      final Result<PrinterDevice> result = await connect(saved);
      return result.fold<Result<PrinterDevice?>>(
        onSuccess: (PrinterDevice d) => Success<PrinterDevice?>(d),
        onFailure: (_) => const Success<PrinterDevice?>(null),
      );
    } on Object {
      return const Success<PrinterDevice?>(null);
    }
  }

  @override
  Future<Result<void>> disconnect() async {
    try {
      if (_connectedDeviceId != null) {
        await _printer.disconnect(_connectedDeviceId!);
      } else {
        await _printer.disconnectAll();
      }
      _connectedDeviceId = null;
      return const Success<void>(null);
    } on Object catch (error) {
      return ErrorResult<void>(PrinterFailure(error.toString()));
    }
  }

  Future<Result<String>> _ensureConnectedDeviceId() async {
    if (_connectedDeviceId != null) {
      final bool connected = await _printer.isConnected(_connectedDeviceId!);
      if (connected) return Success<String>(_connectedDeviceId!);
    }

    final PrinterDevice? saved = await getSavedPrinter();
    if (saved == null) {
      return const ErrorResult<String>(
        PrinterFailure('No printer connected. Please connect a printer first.'),
      );
    }

    final Result<PrinterDevice> reconnected = await connect(saved);
    return reconnected.fold(
      onSuccess: (PrinterDevice d) => Success<String>(d.id),
      onFailure: ErrorResult<String>.new,
    );
  }

  Future<Result<void>> _sendSectionWithSingleRetry(
    ReceiptSectionText section,
  ) async {
    final Result<String> idResult = await _ensureConnectedDeviceId();
    if (idResult is ErrorResult<String>) {
      return ErrorResult<void>(idResult.failure);
    }
    final String deviceId = (idResult as Success<String>).data;

    try {
      await _printer.printReceiptText(
        section,
        deviceId,
        feedCount: 1,
        useCut: true,
      );
      return const Success<void>(null);
    } on Object catch (firstError) {
      // Single reconnect-and-retry attempt on transient Bluetooth drop.
      final PrinterDevice? saved = await getSavedPrinter();
      if (saved != null) {
        final Result<PrinterDevice> retryConn = await connect(saved);
        if (retryConn is Success<PrinterDevice>) {
          try {
            await _printer.printReceiptText(
              section,
              retryConn.data.id,
              feedCount: 1,
              useCut: true,
            );
            return const Success<void>(null);
          } on Object {
            // Fall through to report initial error.
          }
        }
      }
      return ErrorResult<void>(PrinterFailure(firstError.toString()));
    }
  }

  @override
  Future<Result<void>> printTransactionReceipt({
    required ReceiptData receipt,
    required StoreProfile store,
  }) async {
    final PrinterPaperWidth paperWidth = await getPaperWidth();
    _printer.setPaperSize(ReceiptBuilderMapper.toPaperSize(paperWidth));
    final ReceiptSectionText section =
        ReceiptBuilderMapper.buildTransactionReceipt(
      receipt: receipt,
      store: store,
      paperWidth: paperWidth,
    );
    return _sendSectionWithSingleRetry(section);
  }

  @override
  Future<Result<void>> printClosingReport({
    required ClosingReportData report,
    required StoreProfile store,
  }) async {
    final PrinterPaperWidth paperWidth = await getPaperWidth();
    _printer.setPaperSize(ReceiptBuilderMapper.toPaperSize(paperWidth));
    final ReceiptSectionText section = ReceiptBuilderMapper.buildClosingReport(
      report: report,
      store: store,
      paperWidth: paperWidth,
    );
    return _sendSectionWithSingleRetry(section);
  }

  @override
  Future<Result<void>> printDebtPaymentReceipt({
    required DebtPaymentReceiptData payment,
    required StoreProfile store,
  }) async {
    final PrinterPaperWidth paperWidth = await getPaperWidth();
    _printer.setPaperSize(ReceiptBuilderMapper.toPaperSize(paperWidth));
    final ReceiptSectionText section =
        ReceiptBuilderMapper.buildDebtPaymentReceipt(
      payment: payment,
      store: store,
      paperWidth: paperWidth,
    );
    return _sendSectionWithSingleRetry(section);
  }

  @override
  Future<Result<void>> printTestPage({required StoreProfile store}) async {
    final PrinterPaperWidth paperWidth = await getPaperWidth();
    _printer.setPaperSize(ReceiptBuilderMapper.toPaperSize(paperWidth));
    final ReceiptSectionText section = ReceiptBuilderMapper.buildTestReceipt(
      store: store,
      paperWidth: paperWidth,
    );
    return _sendSectionWithSingleRetry(section);
  }
}
