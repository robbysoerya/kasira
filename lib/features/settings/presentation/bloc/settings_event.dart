part of 'settings_bloc.dart';

sealed class SettingsEvent extends Equatable {
  const SettingsEvent();

  @override
  List<Object?> get props => <Object?>[];
}

final class SettingsStarted extends SettingsEvent {
  const SettingsStarted();
}

final class SettingsStoreInfoSaved extends SettingsEvent {
  const SettingsStoreInfoSaved({
    required this.name,
    required this.address,
    required this.phone,
  });

  final String name;
  final String address;
  final String phone;

  @override
  List<Object?> get props => <Object?>[name, address, phone];
}

final class SettingsReceiptFooterSaved extends SettingsEvent {
  const SettingsReceiptFooterSaved(this.footer);

  final String footer;

  @override
  List<Object?> get props => <Object?>[footer];
}

final class SettingsBarcodeActionSaved extends SettingsEvent {
  const SettingsBarcodeActionSaved(this.action);

  final UnknownBarcodeAction action;

  @override
  List<Object?> get props => <Object?>[action];
}

final class SettingsAutoPrintToggled extends SettingsEvent {
  const SettingsAutoPrintToggled(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => <Object?>[enabled];
}

final class SettingsQrisImageUpdated extends SettingsEvent {
  const SettingsQrisImageUpdated(this.sourcePath);

  final String sourcePath;

  @override
  List<Object?> get props => <Object?>[sourcePath];
}

final class SettingsQrisImageCleared extends SettingsEvent {
  const SettingsQrisImageCleared();
}

final class SettingsClearAllDataRequested extends SettingsEvent {
  const SettingsClearAllDataRequested();
}

final class _SettingsUpdated extends SettingsEvent {
  const _SettingsUpdated(this.data);

  final AppSettingsData data;

  @override
  List<Object?> get props => <Object?>[data];
}

final class _NeedsBackupUpdated extends SettingsEvent {
  const _NeedsBackupUpdated(this.needsBackup);

  final bool needsBackup;

  @override
  List<Object?> get props => <Object?>[needsBackup];
}
