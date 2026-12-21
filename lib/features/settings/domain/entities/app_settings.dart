import 'package:equatable/equatable.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../printer/domain/entities/printer_device.dart';

enum UnknownBarcodeAction {
  promptCreate,
  reject;

  static UnknownBarcodeAction fromStorageString(String? raw) {
    return raw == AppConstants.unknownBarcodeReject
        ? UnknownBarcodeAction.reject
        : UnknownBarcodeAction.promptCreate;
  }

  String toStorageString() {
    return switch (this) {
      UnknownBarcodeAction.promptCreate =>
        AppConstants.unknownBarcodePromptCreate,
      UnknownBarcodeAction.reject => AppConstants.unknownBarcodeReject,
    };
  }
}

class AppSettingsData extends Equatable {
  const AppSettingsData({
    this.storeName = AppConstants.defaultStoreName,
    this.storeAddress = '',
    this.storePhone = '',
    this.receiptFooter = AppConstants.defaultReceiptFooter,
    this.unknownBarcodeAction = UnknownBarcodeAction.promptCreate,
    this.autoPrintReceipt = false,
    this.lastBackupTime,
    this.qrisImagePath,
  });

  final String storeName;
  final String storeAddress;
  final String storePhone;
  final String receiptFooter;
  final UnknownBarcodeAction unknownBarcodeAction;
  final bool autoPrintReceipt;
  final DateTime? lastBackupTime;
  final String? qrisImagePath;

  StoreProfile toStoreProfile() {
    return StoreProfile(
      name: storeName,
      address: storeAddress,
      phone: storePhone,
      receiptFooter: receiptFooter,
    );
  }

  AppSettingsData copyWith({
    String? storeName,
    String? storeAddress,
    String? storePhone,
    String? receiptFooter,
    UnknownBarcodeAction? unknownBarcodeAction,
    bool? autoPrintReceipt,
    DateTime? lastBackupTime,
    bool clearLastBackupTime = false,
    String? qrisImagePath,
    bool clearQrisImagePath = false,
  }) {
    return AppSettingsData(
      storeName: storeName ?? this.storeName,
      storeAddress: storeAddress ?? this.storeAddress,
      storePhone: storePhone ?? this.storePhone,
      receiptFooter: receiptFooter ?? this.receiptFooter,
      unknownBarcodeAction: unknownBarcodeAction ?? this.unknownBarcodeAction,
      autoPrintReceipt: autoPrintReceipt ?? this.autoPrintReceipt,
      lastBackupTime: clearLastBackupTime
          ? null
          : (lastBackupTime ?? this.lastBackupTime),
      qrisImagePath: clearQrisImagePath
          ? null
          : (qrisImagePath ?? this.qrisImagePath),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        storeName,
        storeAddress,
        storePhone,
        receiptFooter,
        unknownBarcodeAction,
        autoPrintReceipt,
        lastBackupTime,
        qrisImagePath,
      ];
}
