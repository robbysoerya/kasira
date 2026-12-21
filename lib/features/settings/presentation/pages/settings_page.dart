import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_grouped_list.dart';
import '../../../backup/presentation/bloc/backup_bloc.dart';
import '../../../lan_sync/domain/entities/lan_sync_models.dart';
import '../../../lan_sync/presentation/bloc/lan_sync_bloc.dart';
import '../../../lan_sync/presentation/widgets/lan_sync_status_widgets.dart';
import '../../../printer/domain/entities/printer_device.dart';
import '../../../printer/presentation/bloc/printer_bloc.dart';
import '../../domain/entities/app_settings.dart';
import '../bloc/settings_bloc.dart';
import '../mixins/settings_page_mixin.dart';
import '../widgets/settings_sheets.dart';

/// Native Swiss grouped drill-down Settings screen.
///
/// Lifecycle, overlay orchestration, and sheet launchers live in
/// [SettingsPageMixin] (zero `setState` calls).
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> with SettingsPageMixin {
  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: <BlocListener<dynamic, dynamic>>[
        BlocListener<SettingsBloc, SettingsState>(
          listenWhen: (SettingsState prev, SettingsState curr) =>
              prev.feedbackNonce != curr.feedbackNonce,
          listener: handleSettingsFeedback,
        ),
        BlocListener<PrinterBloc, PrinterState>(
          listenWhen: (PrinterState prev, PrinterState curr) =>
              prev.feedbackNonce != curr.feedbackNonce,
          listener: handlePrinterFeedback,
        ),
        BlocListener<BackupBloc, BackupState>(
          listenWhen: (BackupState prev, BackupState curr) =>
              prev.isBusy != curr.isBusy,
          listener: (BuildContext context, BackupState state) {
            syncBackupProgressOverlay(context, state.isBusy);
          },
        ),
        BlocListener<BackupBloc, BackupState>(
          listenWhen: (BackupState prev, BackupState curr) =>
              prev.feedbackNonce != curr.feedbackNonce,
          listener: handleBackupFeedback,
        ),
      ],
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          surfaceTintColor: Colors.transparent,
          title: Text(
            context.l10n.settingsTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.headline,
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: context.screen.contentMaxWidth,
            ),
            child: BlocBuilder<SettingsBloc, SettingsState>(
              builder: (BuildContext context, SettingsState settingsState) {
                final AppSettingsData data = settingsState.data;
                final bool hasQris = settingsState.hasQrisImage;
                final String barcodeLabel =
                    data.unknownBarcodeAction ==
                            UnknownBarcodeAction.promptCreate
                        ? context.l10n.settingsBarcodePromptCreate
                        : context.l10n.settingsBarcodeReject;
                final DateTime? lastBackup = data.lastBackupTime;
                final double hPad = context.screen.horizontalPadding;

                return ListView(
                  padding: EdgeInsets.fromLTRB(
                    hPad,
                    AppSpacing.md,
                    hPad,
                    AppSpacing.xxl,
                  ),
                  children: <Widget>[
                    SettingsProfileBanner(
                      onSignOut: () => confirmSignOut(context),
                    ),

                    if (settingsState.needsBackup) ...<Widget>[
                      SettingsBackupReminderBanner(
                        onTap: () => openBackupSheet(context),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],

                    AppGroupedSection(
                      title: context.l10n.settingsStoreGroupTitle,
                      dividerIndent: 58,
                      children: <Widget>[
                        AppChevronRow(
                          leadingIcon: Icons.storefront_outlined,
                          label: context.l10n.settingsStoreInfoSection,
                          value: data.storeName.trim().isNotEmpty
                              ? data.storeName.trim()
                              : '—',
                          onTap: () => openStoreInfoSheet(context, data),
                        ),
                        AppChevronRow(
                          leadingIcon: Icons.receipt_long_outlined,
                          label: context.l10n.settingsReceiptFooterSection,
                          value: data.receiptFooter.trim().isNotEmpty
                              ? data.receiptFooter.trim()
                              : context.l10n.receiptDefaultFooter,
                          onTap: () => openReceiptFooterSheet(context, data),
                        ),
                        AppChevronRow(
                          leadingIcon: Icons.qr_code_2_rounded,
                          label: context.l10n.settingsQrisSection,
                          statusDotColor: hasQris
                              ? AppColors.success
                              : AppColors.textTertiary,
                          value: hasQris
                              ? context.l10n.settingsQrisActive
                              : context.l10n.settingsQrisNotSet,
                          onTap: () => openQrisSheet(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),

                    BlocBuilder<PrinterBloc, PrinterState>(
                      builder: (
                        BuildContext context,
                        PrinterState printerState,
                      ) {
                        final String paperTag =
                            printerState.paperWidth == PrinterPaperWidth.mm80
                                ? '80mm'
                                : '58mm';
                        final String autoTag = data.autoPrintReceipt
                            ? ' · ${context.l10n.settingsPrinterAutoPrintOn}'
                            : '';
                        final String printerValue = printerState.isConnecting
                            ? context.l10n.settingsPrinterConnecting
                            : (printerState.savedDevice != null
                                ? '${printerState.savedDevice!.displayName} · $paperTag$autoTag'
                                : '${context.l10n.settingsPrinterNone} · $paperTag$autoTag');

                        return AppGroupedSection(
                          title: context.l10n.settingsHardwareGroupTitle,
                          dividerIndent: 58,
                          children: <Widget>[
                            AppChevronRow(
                              leadingIcon: Icons.print_outlined,
                              label: context.l10n.settingsPrinterSection,
                              statusDotColor: printerState.isConnecting
                                  ? AppColors.primary
                                  : (printerState.isConnected
                                      ? AppColors.success
                                      : AppColors.textTertiary),
                              value: printerValue,
                              onTap: () => openPrinterSheet(context),
                            ),
                            AppChevronRow(
                              leadingIcon: Icons.qr_code_scanner_rounded,
                              label: context.l10n.settingsBarcodeSection,
                              value: barcodeLabel,
                              onTap: () => openBarcodeSheet(
                                context,
                                data.unknownBarcodeAction,
                              ),
                            ),
                            if (LanSyncReader.maybeOf(context) != null)
                              BlocBuilder<LanSyncBloc, LanSyncState>(
                                builder: (
                                  BuildContext ctx,
                                  LanSyncState lanState,
                                ) {
                                  final (String value, Color dotColor) =
                                      switch (lanState.role) {
                                    LanSyncRole.standalone => (
                                        ctx.l10n.lanSyncStatusOff,
                                        AppColors.textTertiary,
                                      ),
                                    LanSyncRole.host => (
                                        ctx.l10n.lanSyncStatusHosting(
                                          lanState.snapshot.connectedPeerCount,
                                        ),
                                        AppColors.success,
                                      ),
                                    LanSyncRole.client => switch (
                                        lanState.status) {
                                        LanSyncConnectionStatus.connected => (
                                            ctx.l10n.lanSyncStatusConnected,
                                            AppColors.success,
                                          ),
                                        LanSyncConnectionStatus.syncing => (
                                            ctx.l10n.lanSyncStatusSyncing,
                                            AppColors.primary,
                                          ),
                                        _ => (
                                            lanState.snapshot
                                                        .pendingOutboxCount >
                                                    0
                                                ? ctx.l10n
                                                    .lanSyncStatusOfflinePending(
                                                    lanState.snapshot
                                                        .pendingOutboxCount,
                                                  )
                                                : ctx.l10n.lanSyncStatusOffline,
                                            AppColors.warning,
                                          ),
                                      },
                                  };
                                  return AppChevronRow(
                                    leadingIcon: Icons.wifi_tethering_rounded,
                                    label: ctx.l10n.lanSyncSectionTitle,
                                    statusDotColor: dotColor,
                                    value: value,
                                    onTap: () => openLanSyncSheet(ctx),
                                  );
                                },
                              ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),

                    BlocSelector<BackupBloc, BackupState, bool>(
                      selector: (BackupState b) => b.isBusy,
                      builder: (BuildContext context, bool isBackupBusy) {
                        final bool isClientReadOnly =
                            LanSyncReader.watchIsClientReadOnly(context);
                        final bool isDangerDisabled =
                            isBackupBusy ||
                            settingsState.isBusy ||
                            isClientReadOnly;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            AppGroupedSection(
                              title: context.l10n.settingsDataGroupTitle,
                              dividerIndent: 58,
                              children: <Widget>[
                                AppChevronRow(
                                  leadingIcon: Icons.cloud_outlined,
                                  label: context.l10n.settingsBackupSection,
                                  statusDotColor: isBackupBusy
                                      ? AppColors.primary
                                      : (settingsState.needsBackup
                                          ? AppColors.warning
                                          : (lastBackup != null
                                              ? AppColors.success
                                              : null)),
                                  value: isBackupBusy
                                      ? context.l10n.commonLoading
                                      : (lastBackup != null
                                          ? AppFormatters.date(lastBackup)
                                          : '—'),
                                  onTap: () => openBackupSheet(context),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.lg),

                            AppGroupedSection(
                              title: context.l10n.settingsDangerZone,
                              dividerIndent: 58,
                              children: <Widget>[
                                AppChevronRow(
                                  leadingIcon: Icons.delete_forever_outlined,
                                  label: context.l10n.settingsClearAllData,
                                  isDestructive: true,
                                  showChevron: false,
                                  onTap: isDangerDisabled
                                      ? null
                                      : () => confirmClearAll(context),
                                ),
                              ],
                            ),
                          ],
                        );
                      },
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
