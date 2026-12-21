import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/failure_l10n.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/widgets/app_confirm_dialog.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/barcode_scanner_sheet.dart';
import '../../domain/entities/lan_sync_models.dart';
import '../bloc/lan_sync_bloc.dart';
import '../widgets/lan_sync_settings_sheet.dart';

/// Lifecycle, role-tab state, QR scanner trigger, and feedback handlers for
/// [LanSyncSettingsSheet] (zero `setState` calls).
mixin LanSyncSettingsSheetMixin on State<LanSyncSettingsSheet> {
  @protected
  late final ValueNotifier<LanSyncRole> selectedTabNotifier;
  @protected
  late final TextEditingController deviceNameController;

  @override
  void initState() {
    super.initState();
    final LanSyncState state = context.read<LanSyncBloc>().state;
    selectedTabNotifier = ValueNotifier<LanSyncRole>(state.role);
    final String initialName = state.snapshot.config.deviceName.trim();
    deviceNameController = TextEditingController(
      text: initialName.isNotEmpty ? initialName : 'Kasir 2',
    );
  }

  @override
  void dispose() {
    selectedTabNotifier.dispose();
    deviceNameController.dispose();
    super.dispose();
  }

  @protected
  void selectRoleTab(LanSyncRole role) {
    unawaited(HapticFeedback.selectionClick());
    selectedTabNotifier.value = role;
  }

  @protected
  void handleLanSyncFeedback(BuildContext context, LanSyncState state) {
    switch (state.feedbackType) {
      case LanSyncFeedbackType.hostStarted:
        selectedTabNotifier.value = LanSyncRole.host;
        AppToast.show(
          context,
          context.l10n.lanSyncHostStarted,
          type: ToastType.success,
        );
      case LanSyncFeedbackType.pairedSuccess:
        selectedTabNotifier.value = LanSyncRole.client;
        AppToast.show(
          context,
          context.l10n.lanSyncPairedSuccess,
          type: ToastType.success,
        );
      case LanSyncFeedbackType.synced:
        AppToast.show(
          context,
          context.l10n.lanSyncSyncedSuccess,
          type: ToastType.success,
        );
      case LanSyncFeedbackType.peerRevoked:
        AppToast.show(context, context.l10n.lanSyncPeerRevoked);
      case LanSyncFeedbackType.switchedStandalone:
        selectedTabNotifier.value = LanSyncRole.standalone;
        AppToast.show(context, context.l10n.lanSyncSwitchedStandalone);
      case LanSyncFeedbackType.error:
        final failure = state.failure;
        if (failure != null) {
          AppToast.show(
            context,
            failure.toLocalizedMessage(context.l10n),
            type: ToastType.error,
          );
        }
      case LanSyncFeedbackType.none:
        break;
    }
  }

  @protected
  Future<void> scanHostQrAndPair(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final String? scanned = widget.onScanPairingQr != null
        ? await widget.onScanPairingQr!(context)
        : await BarcodeScannerSheet.show(context);
    if (!mounted || scanned == null || scanned.trim().isEmpty) return;

    final String name = deviceNameController.text.trim().isEmpty
        ? 'Kasir Pembantu'
        : deviceNameController.text.trim();
    if (!this.context.mounted) return;
    this.context.read<LanSyncBloc>().add(
          LanSyncPairWithQrRequested(rawQr: scanned.trim(), deviceName: name),
        );
  }

  @protected
  Future<void> confirmRevokePeer(
    BuildContext context,
    SyncPeerInfo peer,
  ) async {
    final bool confirmed = await AppConfirmDialog.show(
      context,
      title: context.l10n.lanSyncRevokeConfirmTitle,
      message: context.l10n.lanSyncRevokeConfirmBody(peer.deviceName),
      confirmLabel: context.l10n.lanSyncRevokeDevice,
      isDestructive: true,
      icon: Icons.link_off_rounded,
    );
    if (confirmed && context.mounted) {
      unawaited(HapticFeedback.mediumImpact());
      context.read<LanSyncBloc>().add(LanSyncRevokePeerRequested(peer.deviceId));
    }
  }
}
