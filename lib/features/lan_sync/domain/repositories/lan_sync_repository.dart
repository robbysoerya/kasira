import 'dart:io';

import 'package:equatable/equatable.dart';

import '../../../../core/error/result.dart';
import '../../../printer/domain/entities/printer_device.dart';
import '../entities/lan_sync_models.dart';

class LanSyncRuntimeSnapshot extends Equatable {
  const LanSyncRuntimeSnapshot({
    this.config = const LanSyncConfig(),
    this.status = LanSyncConnectionStatus.idle,
    this.pairingPayload,
    this.peers = const <SyncPeerInfo>[],
    this.connectedPeerCount = 0,
    this.pendingOutboxCount = 0,
    this.hostPrinterStatus = const HostPrinterStatus(),
    this.lastSyncedAt,
    this.lastError,
  });

  final LanSyncConfig config;
  final LanSyncConnectionStatus status;
  final PairingPayload? pairingPayload;
  final List<SyncPeerInfo> peers;
  final int connectedPeerCount;
  final int pendingOutboxCount;
  final HostPrinterStatus hostPrinterStatus;
  final DateTime? lastSyncedAt;
  final String? lastError;

  LanSyncRole get role => config.role;
  bool get isClientReadOnly => config.isClientReadOnly;
  bool get canPrintViaHost =>
      role == LanSyncRole.client &&
      (status == LanSyncConnectionStatus.connected ||
          status == LanSyncConnectionStatus.syncing) &&
      hostPrinterStatus.isConnected;

  LanSyncRuntimeSnapshot copyWith({
    LanSyncConfig? config,
    LanSyncConnectionStatus? status,
    PairingPayload? pairingPayload,
    bool clearPairingPayload = false,
    List<SyncPeerInfo>? peers,
    int? connectedPeerCount,
    int? pendingOutboxCount,
    HostPrinterStatus? hostPrinterStatus,
    DateTime? lastSyncedAt,
    String? lastError,
    bool clearError = false,
  }) {
    return LanSyncRuntimeSnapshot(
      config: config ?? this.config,
      status: status ?? this.status,
      pairingPayload: clearPairingPayload
          ? null
          : (pairingPayload ?? this.pairingPayload),
      peers: peers ?? this.peers,
      connectedPeerCount: connectedPeerCount ?? this.connectedPeerCount,
      pendingOutboxCount: pendingOutboxCount ?? this.pendingOutboxCount,
      hostPrinterStatus: hostPrinterStatus ?? this.hostPrinterStatus,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        config,
        status,
        pairingPayload,
        peers,
        connectedPeerCount,
        pendingOutboxCount,
        hostPrinterStatus,
        lastSyncedAt,
        lastError,
      ];
}

abstract interface class LanSyncRepository {
  LanSyncRuntimeSnapshot get currentSnapshot;
  Stream<LanSyncRuntimeSnapshot> watchSnapshot();

  Future<void> initialize();

  Future<Result<PairingPayload>> startHost({
    String? hostName,
    int preferredPort = 8765,
    InternetAddress? bindAddress,
  });

  Future<Result<PairingPayload>> refreshPairingQr();
  Future<Result<void>> revokePeer(String deviceId);

  Future<Result<void>> pairWithQr(
    String rawQr, {
    String deviceName = 'Kasir Pembantu',
  });

  Future<Result<void>> syncNow();
  Future<void> switchToStandalone();
  Future<void> openBatteryOptimizationSettings();

  void updateHostPrinterStatus(HostPrinterStatus status);

  Future<Result<void>> printTransactionViaHost({
    required ReceiptData receipt,
    required StoreProfile store,
  });

  Future<Result<void>> printDebtPaymentViaHost({
    required DebtPaymentReceiptData payment,
    required StoreProfile store,
  });

  Future<Result<void>> printClosingReportViaHost({
    required ClosingReportData report,
    required StoreProfile store,
  });

  Future<void> dispose();
}
