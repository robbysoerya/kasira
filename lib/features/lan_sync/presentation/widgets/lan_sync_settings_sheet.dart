import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_grouped_list.dart';
import '../../../../core/widgets/app_product_avatar.dart';
import '../../../../core/widgets/app_sheet_header.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../../../core/widgets/barcode_scanner_sheet.dart';
import '../../domain/entities/lan_sync_models.dart';
import '../../domain/repositories/lan_sync_repository.dart';
import '../bloc/lan_sync_bloc.dart';
import '../mixins/lan_sync_sheet_mixin.dart';

/// Drill-down bottom sheet for configuring Multi-Cashier Wi-Fi LAN Sync
/// (`Mandiri` · `Kasir Utama` · `Kasir Pembantu`).
///
/// Lifecycle & QR pairing orchestration live in [LanSyncSettingsSheetMixin]
/// (zero `setState` calls).
class LanSyncSettingsSheet extends StatefulWidget {
  const LanSyncSettingsSheet({
    super.key,
    this.onScanPairingQr,
  });

  final BarcodeScannerInvoker? onScanPairingQr;

  static Future<void> show(
    BuildContext context, {
    BarcodeScannerInvoker? onScanPairingQr,
  }) {
    final LanSyncBloc bloc = context.read<LanSyncBloc>();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => BlocProvider<LanSyncBloc>.value(
        value: bloc,
        child: LanSyncSettingsSheet(onScanPairingQr: onScanPairingQr),
      ),
    );
  }

  @override
  State<LanSyncSettingsSheet> createState() => _LanSyncSettingsSheetState();
}

class _LanSyncSettingsSheetState extends State<LanSyncSettingsSheet>
    with LanSyncSettingsSheetMixin {
  @override
  Widget build(BuildContext context) {
    final double keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return BlocListener<LanSyncBloc, LanSyncState>(
      listenWhen: (LanSyncState prev, LanSyncState curr) =>
          prev.feedbackNonce != curr.feedbackNonce,
      listener: handleLanSyncFeedback,
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.88,
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              context.screen.horizontalPadding,
              0,
              context.screen.horizontalPadding,
              AppSpacing.md + keyboardInset,
            ),
            child: BlocBuilder<LanSyncBloc, LanSyncState>(
              builder: (BuildContext context, LanSyncState state) {
                final LanSyncRuntimeSnapshot snap = state.snapshot;

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    AppSheetHeader(
                      title: context.l10n.lanSyncSectionTitle,
                      subtitle: context.l10n.lanSyncSheetSubtitle,
                      trailing: Material(
                        color: AppColors.surfaceSecondary,
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => Navigator.of(context).pop(),
                          child: const SizedBox(
                            width: 34,
                            height: 34,
                            child: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ValueListenableBuilder<LanSyncRole>(
                      valueListenable: selectedTabNotifier,
                      builder:
                          (BuildContext context, LanSyncRole activeTab, _) {
                        return AppSegmentedPill<LanSyncRole>(
                          items: <(LanSyncRole, String)>[
                            (
                              LanSyncRole.standalone,
                              context.l10n.lanSyncRoleStandalone,
                            ),
                            (
                              LanSyncRole.host,
                              context.l10n.lanSyncRoleHost,
                            ),
                            (
                              LanSyncRole.client,
                              context.l10n.lanSyncRoleClient,
                            ),
                          ],
                          selected: activeTab,
                          onChanged: selectRoleTab,
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Flexible(
                      child: SingleChildScrollView(
                        child: ValueListenableBuilder<LanSyncRole>(
                          valueListenable: selectedTabNotifier,
                          builder:
                              (BuildContext context, LanSyncRole activeTab, _) {
                            return switch (activeTab) {
                              LanSyncRole.standalone =>
                                _StandaloneTab(state: state),
                              LanSyncRole.host => _HostTab(
                                  state: state,
                                  snap: snap,
                                  onRevokePeer: (SyncPeerInfo peer) =>
                                      confirmRevokePeer(context, peer),
                                ),
                              LanSyncRole.client => _ClientTab(
                                  state: state,
                                  snap: snap,
                                  deviceNameController: deviceNameController,
                                  onScanQr: () => scanHostQrAndPair(context),
                                ),
                            };
                          },
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _StandaloneTab extends StatelessWidget {
  const _StandaloneTab({required this.state});

  final LanSyncState state;

  @override
  Widget build(BuildContext context) {
    final bool isCurrentlyStandalone = state.role == LanSyncRole.standalone;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: AppRadius.lgAll,
          ),
          child: Row(
            children: <Widget>[
              const Icon(
                Icons.smartphone_rounded,
                size: 22,
                color: AppColors.ink,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  isCurrentlyStandalone
                      ? context.l10n.lanSyncStatusOff
                      : context.l10n.lanSyncSwitchStandalone,
                  style: AppTypography.bodyMedium,
                ),
              ),
            ],
          ),
        ),
        if (!isCurrentlyStandalone) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
            ),
            onPressed: state.isBusy
                ? null
                : () {
                    unawaited(HapticFeedback.mediumImpact());
                    context
                        .read<LanSyncBloc>()
                        .add(const LanSyncStandaloneRequested());
                  },
            icon: const Icon(Icons.power_settings_new_rounded, size: 18),
            label: Text(context.l10n.lanSyncSwitchStandalone),
          ),
        ],
      ],
    );
  }
}

class _HostTab extends StatelessWidget {
  const _HostTab({
    required this.state,
    required this.snap,
    required this.onRevokePeer,
  });

  final LanSyncState state;
  final LanSyncRuntimeSnapshot snap;
  final ValueChanged<SyncPeerInfo> onRevokePeer;

  @override
  Widget build(BuildContext context) {
    final bool isHostActive =
        state.role == LanSyncRole.host &&
            state.status == LanSyncConnectionStatus.hosting;
    final PairingPayload? qr = snap.pairingPayload;

    if (!isHostActive) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: AppRadius.lgAll,
            ),
            child: Text(
              context.l10n.lanSyncPairingQrHint,
              style: AppTypography.bodyMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.ink,
              foregroundColor: Colors.white,
            ),
            onPressed: state.isBusy
                ? null
                : () {
                    unawaited(HapticFeedback.lightImpact());
                    context
                        .read<LanSyncBloc>()
                        .add(const LanSyncStartHostRequested());
                  },
            icon: state.isBusy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.wifi_tethering_rounded, size: 18),
            label: Text(context.l10n.lanSyncStartHost),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: <Widget>[
            AppStatusBadge(
              label: context.l10n.lanSyncStatusHosting(snap.connectedPeerCount),
              tone: AppBadgeTone.success,
              showDot: true,
            ),
            if (snap.config.hostIp.isNotEmpty)
              AppStatusBadge(
                label: '${snap.config.hostIp}:${snap.config.hostPort}',
                tone: AppBadgeTone.neutral,
              ),
          ],
        ),
        if (qr != null) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: AppRadius.lgAll,
            ),
            child: Column(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: QrImageView(
                    data: qr.encodeQr(),
                    version: QrVersions.auto,
                    size: 184,
                    backgroundColor: Colors.white,
                    eyeStyle: const QrEyeStyle(
                      eyeShape: QrEyeShape.square,
                      color: AppColors.ink,
                    ),
                    dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  context.l10n.lanSyncPairingQrHint,
                  textAlign: TextAlign.center,
                  style: AppTypography.label.copyWith(
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                TextButton.icon(
                  onPressed: () {
                    unawaited(HapticFeedback.selectionClick());
                    context
                        .read<LanSyncBloc>()
                        .add(const LanSyncRefreshQrRequested());
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: Text(context.l10n.lanSyncRefreshQr),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        AppGroupedSection(
          title: context.l10n.lanSyncPairedDevicesTitle(snap.peers.length),
          children: snap.peers.isEmpty
              ? <Widget>[
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Text(
                      context.l10n.lanSyncNoPairedDevices,
                      style: AppTypography.bodyMuted,
                    ),
                  ),
                ]
              : snap.peers.map((SyncPeerInfo peer) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: 10,
                    ),
                    child: Row(
                      children: <Widget>[
                        const Icon(
                          Icons.phone_android_rounded,
                          size: 18,
                          color: AppColors.ink,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                peer.deviceName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.subtitle.copyWith(
                                  fontSize: 14,
                                ),
                              ),
                              if (peer.lastSeenAt != null)
                                Text(
                                  AppFormatters.dateTime(peer.lastSeenAt!),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.label.copyWith(
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.danger,
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () => onRevokePeer(peer),
                          child: Text(context.l10n.lanSyncRevokeDevice),
                        ),
                      ],
                    ),
                  );
                }).toList(growable: false),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: AppRadius.mdAll,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.battery_saver_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      context.l10n.lanSyncBatteryHint,
                      style: AppTypography.label.copyWith(
                        color: AppColors.primaryHover,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: () => context
                      .read<LanSyncBloc>()
                      .add(const LanSyncOpenBatterySettingsRequested()),
                  child: Text(context.l10n.lanSyncBatteryButton),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ClientTab extends StatelessWidget {
  const _ClientTab({
    required this.state,
    required this.snap,
    required this.deviceNameController,
    required this.onScanQr,
  });

  final LanSyncState state;
  final LanSyncRuntimeSnapshot snap;
  final TextEditingController deviceNameController;
  final VoidCallback onScanQr;

  @override
  Widget build(BuildContext context) {
    final bool isClientPaired = state.role == LanSyncRole.client;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (isClientPaired) ...<Widget>[
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              AppStatusBadge(
                label: switch (state.status) {
                  LanSyncConnectionStatus.connected =>
                    context.l10n.lanSyncStatusConnected,
                  LanSyncConnectionStatus.syncing =>
                    context.l10n.lanSyncStatusSyncing,
                  LanSyncConnectionStatus.offline => snap.pendingOutboxCount > 0
                      ? context.l10n
                          .lanSyncStatusOfflinePending(snap.pendingOutboxCount)
                      : context.l10n.lanSyncStatusOffline,
                  _ => context.l10n.lanSyncStatusOffline,
                },
                tone: state.status == LanSyncConnectionStatus.connected
                    ? AppBadgeTone.success
                    : (state.status == LanSyncConnectionStatus.syncing
                        ? AppBadgeTone.primary
                        : AppBadgeTone.warning),
                showDot: true,
              ),
              if (snap.config.hostName.isNotEmpty)
                AppStatusBadge(
                  label: snap.config.hostName,
                  tone: AppBadgeTone.neutral,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: AppRadius.mdAll,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      snap.pendingOutboxCount > 0
                          ? Icons.cloud_upload_outlined
                          : Icons.check_circle_outline_rounded,
                      size: 17,
                      color: snap.pendingOutboxCount > 0
                          ? AppColors.warning
                          : AppColors.success,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        snap.pendingOutboxCount > 0
                            ? context.l10n
                                .lanSyncPendingCount(snap.pendingOutboxCount)
                            : context.l10n.lanSyncAllSynced,
                        style: AppTypography.label.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.print_outlined,
                      size: 17,
                      color: snap.hostPrinterStatus.isConnected
                          ? AppColors.primary
                          : AppColors.textTertiary,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        snap.hostPrinterStatus.isConnected
                            ? context.l10n.lanSyncHostPrinterReady(
                                snap.hostPrinterStatus.printerName ?? 'Thermal',
                              )
                            : context.l10n.lanSyncHostPrinterUnavailable,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.label.copyWith(
                          color: snap.hostPrinterStatus.isConnected
                              ? AppColors.primary
                              : AppColors.textTertiary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.ink,
              foregroundColor: Colors.white,
            ),
            onPressed: state.isBusy
                ? null
                : () {
                    unawaited(HapticFeedback.lightImpact());
                    context
                        .read<LanSyncBloc>()
                        .add(const LanSyncManualSyncRequested());
                  },
            icon: const Icon(Icons.sync_rounded, size: 18),
            label: Text(context.l10n.lanSyncSyncNow),
          ),
          const SizedBox(height: AppSpacing.xs),
          OutlinedButton.icon(
            onPressed: state.isBusy ? null : onScanQr,
            icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
            label: Text(context.l10n.lanSyncScanQrToPair),
          ),
        ] else ...<Widget>[
          TextField(
            controller: deviceNameController,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: context.l10n.lanSyncDeviceNameLabel,
              prefixIcon: const Icon(Icons.badge_outlined, size: 20),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: AppRadius.mdAll,
            ),
            child: Text(
              context.l10n.lanSyncClientPairHint,
              style: AppTypography.label.copyWith(fontWeight: FontWeight.w400),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.ink,
              foregroundColor: Colors.white,
            ),
            onPressed: state.isBusy ? null : onScanQr,
            icon: state.isBusy
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.qr_code_scanner_rounded, size: 18),
            label: Text(context.l10n.lanSyncScanQrToPair),
          ),
        ],
      ],
    );
  }
}
