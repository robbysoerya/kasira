import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/failure_l10n.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/widgets/app_confirm_dialog.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../backup/presentation/bloc/backup_bloc.dart';
import '../../../backup/presentation/widgets/backup_progress_dialog.dart';
import '../../../lan_sync/presentation/widgets/lan_sync_settings_sheet.dart';
import '../../../printer/presentation/bloc/printer_bloc.dart';
import '../../domain/entities/app_settings.dart';
import '../bloc/settings_bloc.dart';
import '../pages/settings_page.dart';
import '../widgets/settings_sheets.dart';

/// Lifecycle, feedback handlers, backup progress overlay, and drill-down sheet
/// launchers for [SettingsPage] (zero `setState` calls).
mixin SettingsPageMixin on State<SettingsPage> {
  Route<void>? _backupProgressRoute;

  @override
  void dispose() {
    _dismissBackupProgressOverlay();
    super.dispose();
  }

  @protected
  void syncBackupProgressOverlay(BuildContext context, bool isBusy) {
    if (isBusy) {
      if (_backupProgressRoute != null) return;
      final BackupBloc backupBloc = context.read<BackupBloc>();
      final DialogRoute<void> route = DialogRoute<void>(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.black54,
        builder: (_) => BlocProvider<BackupBloc>.value(
          value: backupBloc,
          child: const BackupProgressDialog(),
        ),
      );
      _backupProgressRoute = route;
      unawaited(
        Navigator.of(context, rootNavigator: true).push(route).whenComplete(() {
          if (_backupProgressRoute == route) {
            _backupProgressRoute = null;
          }
        }),
      );
    } else {
      _dismissBackupProgressOverlay();
    }
  }

  void _dismissBackupProgressOverlay() {
    final Route<void>? route = _backupProgressRoute;
    _backupProgressRoute = null;
    if (route != null && route.isActive && mounted) {
      Navigator.of(context, rootNavigator: true).removeRoute(route);
    }
  }

  @protected
  void handleSettingsFeedback(BuildContext context, SettingsState state) {
    switch (state.feedbackType) {
      case SettingsFeedbackType.storeSaved:
        AppToast.show(
          context,
          context.l10n.settingsStoreInfoSaved,
          type: ToastType.success,
        );
      case SettingsFeedbackType.footerSaved:
        AppToast.show(
          context,
          context.l10n.settingsReceiptFooterSaved,
          type: ToastType.success,
        );
      case SettingsFeedbackType.barcodeSaved:
        AppToast.show(
          context,
          context.l10n.settingsBarcodeSaved,
          type: ToastType.success,
        );
      case SettingsFeedbackType.qrisSaved:
        AppToast.show(
          context,
          context.l10n.settingsQrisSaved,
          type: ToastType.success,
        );
      case SettingsFeedbackType.qrisCleared:
        AppToast.show(context, context.l10n.settingsQrisDeleted);
      case SettingsFeedbackType.allDataCleared:
        AppToast.show(context, context.l10n.settingsClearAllDone);
      case SettingsFeedbackType.error:
        final failure = state.failure;
        if (failure != null) {
          AppToast.show(
            context,
            failure.toLocalizedMessage(context.l10n),
            type: ToastType.error,
          );
        }
      case SettingsFeedbackType.none:
        break;
    }
  }

  @protected
  void handlePrinterFeedback(BuildContext context, PrinterState state) {
    switch (state.feedbackType) {
      case PrinterFeedbackType.connected:
        AppToast.show(
          context,
          context.l10n.settingsPrinterConnectSuccess,
          type: ToastType.success,
        );
      case PrinterFeedbackType.disconnected:
        AppToast.show(
          context,
          context.l10n.settingsPrinterDisconnectSuccess,
        );
      case PrinterFeedbackType.printed:
        AppToast.show(
          context,
          context.l10n.receiptPrintSuccess,
          type: ToastType.success,
        );
      case PrinterFeedbackType.error:
        final failure = state.failure;
        if (failure != null) {
          AppToast.show(
            context,
            failure.toLocalizedMessage(context.l10n),
            type: ToastType.error,
          );
        }
      case PrinterFeedbackType.none:
        break;
    }
  }

  @protected
  void handleBackupFeedback(BuildContext context, BackupState state) {
    switch (state.feedbackType) {
      case BackupFeedbackType.cloudUploaded:
        AppToast.show(
          context,
          context.l10n.settingsBackupCloudSuccess,
          type: ToastType.success,
        );
      case BackupFeedbackType.localExported:
        AppToast.show(
          context,
          context.l10n.settingsExportLocalSuccess,
          type: ToastType.success,
        );
      case BackupFeedbackType.restored:
        AppToast.show(
          context,
          context.l10n.settingsRestoreSuccess,
          type: ToastType.success,
        );
      case BackupFeedbackType.error:
        final failure = state.failure;
        if (failure != null) {
          AppToast.show(
            context,
            failure.toLocalizedMessage(context.l10n),
            type: ToastType.error,
          );
        }
      case BackupFeedbackType.none:
        break;
    }
  }

  @protected
  Future<void> openStoreInfoSheet(
    BuildContext context,
    AppSettingsData data,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => BlocProvider<SettingsBloc>.value(
        value: context.read<SettingsBloc>(),
        child: StoreInfoSheet(initialData: data),
      ),
    );
  }

  @protected
  Future<void> openReceiptFooterSheet(
    BuildContext context,
    AppSettingsData data,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => BlocProvider<SettingsBloc>.value(
        value: context.read<SettingsBloc>(),
        child: ReceiptFooterSheet(initialFooter: data.receiptFooter),
      ),
    );
  }

  @protected
  Future<void> openQrisSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => BlocProvider<SettingsBloc>.value(
        value: context.read<SettingsBloc>(),
        child: const QrisSheet(),
      ),
    );
  }

  @protected
  Future<void> openBarcodeSheet(
    BuildContext context,
    UnknownBarcodeAction currentAction,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => BlocProvider<SettingsBloc>.value(
        value: context.read<SettingsBloc>(),
        child: BarcodeBehaviorSheet(currentAction: currentAction),
      ),
    );
  }

  @protected
  Future<void> openPrinterSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<PrinterBloc>.value(value: context.read<PrinterBloc>()),
          BlocProvider<SettingsBloc>.value(value: context.read<SettingsBloc>()),
        ],
        child: const PrinterSheet(),
      ),
    );
  }

  @protected
  Future<void> openLanSyncSheet(BuildContext context) async {
    await LanSyncSettingsSheet.show(context);
  }

  @protected
  Future<void> openBackupSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<BackupBloc>.value(value: context.read<BackupBloc>()),
          BlocProvider<SettingsBloc>.value(value: context.read<SettingsBloc>()),
          BlocProvider<AuthBloc>.value(value: context.read<AuthBloc>()),
        ],
        child: const BackupSheet(),
      ),
    );
  }

  @protected
  Future<void> confirmClearAll(BuildContext context) async {
    if (context.read<BackupBloc>().state.isBusy ||
        context.read<SettingsBloc>().state.isBusy) {
      return;
    }
    final bool confirmed = await AppConfirmDialog.show(
      context,
      title: context.l10n.settingsClearAllData,
      message: context.l10n.settingsClearAllBody,
      confirmLabel: context.l10n.settingsClearAllConfirm,
      isDestructive: true,
      icon: Icons.warning_amber_rounded,
    );
    if (confirmed && context.mounted) {
      unawaited(HapticFeedback.mediumImpact());
      context.read<SettingsBloc>().add(const SettingsClearAllDataRequested());
    }
  }

  @protected
  Future<void> confirmSignOut(BuildContext context) async {
    final bool confirmed = await AppConfirmDialog.show(
      context,
      title: context.l10n.authSignOut,
      message: context.l10n.authSignOutConfirm,
      confirmLabel: context.l10n.authSignOut,
      isDestructive: true,
      icon: Icons.logout_rounded,
    );
    if (confirmed && context.mounted) {
      context.read<AuthBloc>().add(const AuthSignOutRequested());
    }
  }
}
