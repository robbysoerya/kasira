part of 'lan_sync_bloc.dart';

sealed class LanSyncEvent extends Equatable {
  const LanSyncEvent();

  @override
  List<Object?> get props => <Object?>[];
}

final class LanSyncStarted extends LanSyncEvent {
  const LanSyncStarted();
}

final class LanSyncStartHostRequested extends LanSyncEvent {
  const LanSyncStartHostRequested({this.hostName});

  final String? hostName;

  @override
  List<Object?> get props => <Object?>[hostName];
}

final class LanSyncRefreshQrRequested extends LanSyncEvent {
  const LanSyncRefreshQrRequested();
}

final class LanSyncPairWithQrRequested extends LanSyncEvent {
  const LanSyncPairWithQrRequested({
    required this.rawQr,
    this.deviceName = 'Kasir Pembantu',
  });

  final String rawQr;
  final String deviceName;

  @override
  List<Object?> get props => <Object?>[rawQr, deviceName];
}

final class LanSyncManualSyncRequested extends LanSyncEvent {
  const LanSyncManualSyncRequested();
}

final class LanSyncRevokePeerRequested extends LanSyncEvent {
  const LanSyncRevokePeerRequested(this.deviceId);

  final String deviceId;

  @override
  List<Object?> get props => <Object?>[deviceId];
}

final class LanSyncStandaloneRequested extends LanSyncEvent {
  const LanSyncStandaloneRequested();
}

final class LanSyncOpenBatterySettingsRequested extends LanSyncEvent {
  const LanSyncOpenBatterySettingsRequested();
}

final class LanSyncHostPrinterStatusUpdated extends LanSyncEvent {
  const LanSyncHostPrinterStatusUpdated(this.status);

  final HostPrinterStatus status;

  @override
  List<Object?> get props => <Object?>[status];
}

final class _LanSyncSnapshotReceived extends LanSyncEvent {
  const _LanSyncSnapshotReceived(this.snapshot);

  final LanSyncRuntimeSnapshot snapshot;

  @override
  List<Object?> get props => <Object?>[snapshot];
}
