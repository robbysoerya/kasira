import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/failure_l10n.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_confirm_dialog.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_grouped_list.dart';
import '../../../../core/widgets/app_product_avatar.dart';
import '../../../../core/widgets/app_sheet_header.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../../auth/domain/entities/auth_account.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../backup/domain/entities/cloud_backup_item.dart';
import '../../../backup/presentation/bloc/backup_bloc.dart';
import '../../../lan_sync/presentation/widgets/lan_sync_status_widgets.dart';
import '../../../printer/domain/entities/printer_device.dart';
import '../../../printer/presentation/bloc/printer_bloc.dart';
import '../../../printer/presentation/widgets/printer_discovery_sheet.dart';
import '../../domain/entities/app_settings.dart';
import '../bloc/settings_bloc.dart';

class _SheetCloseButton extends StatelessWidget {
  const _SheetCloseButton();

  @override
  Widget build(BuildContext context) {
    return Material(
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
    );
  }
}

class SettingsProfileBanner extends StatelessWidget {
  const SettingsProfileBanner({
    required this.onSignOut,
    super.key,
  });

  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final AuthAccount? account =
        context.select((AuthBloc b) => b.state.account);
    if (account == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppGroupedSection(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 14,
            ),
            child: Row(
              children: <Widget>[
                AppProductAvatar(
                  name: account.displayName.isNotEmpty
                      ? account.displayName
                      : 'P',
                  seed: account.email.hashCode,
                  size: 46,
                  borderRadius: 999,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            account.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.subtitle.copyWith(
                              fontSize: 15,
                            ),
                          ),
                          AppStatusBadge(
                            label: account.provider.name.toUpperCase(),
                            tone: AppBadgeTone.primary,
                            compact: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        account.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodyMuted,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                IconButton(
                  tooltip: context.l10n.authSignOut,
                  onPressed: onSignOut,
                  icon: const Icon(
                    Icons.logout_rounded,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsBackupReminderBanner extends StatelessWidget {
  const SettingsBackupReminderBanner({
    required this.onTap,
    super.key,
  });

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.warningSoft,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.lgAll,
        side: const BorderSide(color: AppColors.warningBorder, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.warning,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      context.l10n.settingsBackupReminderTitle,
                      style: AppTypography.subtitle.copyWith(
                        fontSize: 13.5,
                        color: AppColors.warning,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.l10n.settingsBackupReminderBody,
                      style: AppTypography.label.copyWith(
                        fontWeight: FontWeight.w400,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.warning,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StoreInfoSheet extends StatefulWidget {
  const StoreInfoSheet({
    required this.initialData,
    super.key,
  });

  final AppSettingsData initialData;

  @override
  State<StoreInfoSheet> createState() => _StoreInfoSheetState();
}

class _StoreInfoSheetState extends State<StoreInfoSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  late final TextEditingController _phoneController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialData.storeName);
    _addressController =
        TextEditingController(text: widget.initialData.storeAddress);
    _phoneController =
        TextEditingController(text: widget.initialData.storePhone);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _save() {
    unawaited(HapticFeedback.lightImpact());
    context.read<SettingsBloc>().add(
          SettingsStoreInfoSaved(
            name: _nameController.text.trim(),
            address: _addressController.text.trim(),
            phone: _phoneController.text.trim(),
          ),
        );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final double keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg + keyboardInset,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AppSheetHeader(
                title: context.l10n.settingsStoreInfoSection,
                subtitle: context.l10n.settingsStoreInfoHint,
                trailing: const _SheetCloseButton(),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: context.l10n.settingsStoreNameLabel,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _addressController,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: context.l10n.settingsStoreAddressLabel,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _save(),
                decoration: InputDecoration(
                  labelText: context.l10n.settingsStorePhoneLabel,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: _save,
                child: Text(context.l10n.settingsSaveStoreInfo),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ReceiptFooterSheet extends StatefulWidget {
  const ReceiptFooterSheet({
    required this.initialFooter,
    super.key,
  });

  final String initialFooter;

  @override
  State<ReceiptFooterSheet> createState() => _ReceiptFooterSheetState();
}

class _ReceiptFooterSheetState extends State<ReceiptFooterSheet> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialFooter);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    unawaited(HapticFeedback.lightImpact());
    context
        .read<SettingsBloc>()
        .add(SettingsReceiptFooterSaved(_controller.text.trim()));
    Navigator.of(context).pop();
  }

  void _applyDefault(String defaultText) {
    unawaited(HapticFeedback.selectionClick());
    _controller
      ..text = defaultText
      ..selection = TextSelection.collapsed(offset: defaultText.length);
  }

  @override
  Widget build(BuildContext context) {
    final double keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final String defaultFooter = context.l10n.receiptDefaultFooter;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg + keyboardInset,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AppSheetHeader(
                title: context.l10n.settingsReceiptFooterSection,
                subtitle: context.l10n.settingsReceiptFooterHint,
                trailing: const _SheetCloseButton(),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _controller,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: defaultFooter,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: AppColors.primary,
                  ),
                  onPressed: () => _applyDefault(defaultFooter),
                  child: Text(context.l10n.settingsUseDefaultFooter),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: AppRadius.mdAll,
                ),
                child: Column(
                  children: <Widget>[
                    Text(
                      context.l10n.settingsReceiptPreviewLabel.toUpperCase(),
                      style: AppTypography.micro,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '- - - - - - - - - - - - - - - -',
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: AppTypography.mono.copyWith(
                        fontSize: 11,
                        color: AppColors.textTertiary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _controller,
                      builder: (_, TextEditingValue val, _) {
                        final String preview = val.text.trim().isNotEmpty
                            ? val.text.trim()
                            : defaultFooter;
                        return Text(
                          preview,
                          textAlign: TextAlign.center,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.mono.copyWith(
                            fontSize: 12,
                            color: AppColors.textPrimary,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: _save,
                child: Text(context.l10n.commonSave),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class QrisSheet extends StatelessWidget {
  const QrisSheet({super.key});

  Future<void> _pickQrisImage(BuildContext context) async {
    final ImagePicker picker = ImagePicker();
    final XFile? file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 90,
    );
    if (file != null && context.mounted) {
      context.read<SettingsBloc>().add(SettingsQrisImageUpdated(file.path));
    }
  }

  Future<void> _confirmDeleteQris(BuildContext context) async {
    final bool confirmed = await AppConfirmDialog.show(
      context,
      title: context.l10n.settingsQrisDeleteConfirmTitle,
      message: context.l10n.settingsQrisDeleteConfirmBody,
      confirmLabel: context.l10n.commonConfirmDelete,
      isDestructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (confirmed && context.mounted) {
      unawaited(HapticFeedback.mediumImpact());
      context.read<SettingsBloc>().add(const SettingsQrisImageCleared());
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: BlocSelector<SettingsBloc, SettingsState,
            ({String? path, bool hasImage})>(
          selector: (SettingsState s) => (
            path: s.data.qrisImagePath,
            hasImage: s.hasQrisImage,
          ),
          builder: (
            BuildContext context,
            ({String? path, bool hasImage}) qris,
          ) {
            final bool hasImage = qris.hasImage && qris.path != null;

            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  AppSheetHeader(
                    title: context.l10n.settingsQrisSection,
                    subtitle: context.l10n.settingsQrisHint,
                    trailing: const _SheetCloseButton(),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Center(
                    child: hasImage
                        ? Container(
                            padding: const EdgeInsets.all(AppSpacing.xs),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: AppRadius.lgAll,
                            ),
                            child: ClipRRect(
                              borderRadius: AppRadius.mdAll,
                              child: Image.file(
                                File(qris.path!),
                                width: 210,
                                cacheWidth: 420,
                                errorBuilder: (_, _, _) => const SizedBox(
                                  width: 120,
                                  height: 120,
                                  child: Icon(
                                    Icons.broken_image_outlined,
                                    size: 44,
                                    color: AppColors.textTertiary,
                                  ),
                                ),
                              ),
                            ),
                          )
                        : Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: AppRadius.lgAll,
                            ),
                            child: const Icon(
                              Icons.qr_code_2_rounded,
                              size: 48,
                              color: AppColors.textTertiary,
                            ),
                          ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton.icon(
                    onPressed: () => _pickQrisImage(context),
                    icon: const Icon(Icons.upload_outlined, size: 18),
                    label: Text(
                      hasImage
                          ? context.l10n.settingsQrisReplace
                          : context.l10n.settingsQrisUpload,
                    ),
                  ),
                  if (hasImage) ...<Widget>[
                    const SizedBox(height: AppSpacing.xs),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                      ),
                      onPressed: () => _confirmDeleteQris(context),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: Text(context.l10n.commonDelete),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class BarcodeBehaviorSheet extends StatelessWidget {
  const BarcodeBehaviorSheet({
    required this.currentAction,
    super.key,
  });

  final UnknownBarcodeAction currentAction;

  @override
  Widget build(BuildContext context) {
    final List<(UnknownBarcodeAction, String)> options =
        <(UnknownBarcodeAction, String)>[
      (
        UnknownBarcodeAction.promptCreate,
        context.l10n.settingsBarcodePromptCreate,
      ),
      (UnknownBarcodeAction.reject, context.l10n.settingsBarcodeReject),
    ];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AppSheetHeader(
              title: context.l10n.settingsBarcodeSection,
              subtitle: context.l10n.settingsBarcodeHint,
              trailing: const _SheetCloseButton(),
            ),
            const SizedBox(height: AppSpacing.md),
            AppGroupedSection(
              children: <Widget>[
                for (final (UnknownBarcodeAction action, String label)
                    in options)
                  InkWell(
                    onTap: () {
                      unawaited(HapticFeedback.selectionClick());
                      context
                          .read<SettingsBloc>()
                          .add(SettingsBarcodeActionSaved(action));
                      Navigator.of(context).pop();
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: 15,
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              label,
                              style: AppTypography.bodyMedium.copyWith(
                                fontWeight: action == currentAction
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          if (action == currentAction)
                            const Icon(
                              Icons.check_circle_rounded,
                              size: 20,
                              color: AppColors.primary,
                            )
                          else
                            const Icon(
                              Icons.radio_button_unchecked_rounded,
                              size: 20,
                              color: AppColors.borderStrong,
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class PrinterSheet extends StatelessWidget {
  const PrinterSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: BlocBuilder<PrinterBloc, PrinterState>(
          builder: (BuildContext context, PrinterState state) {
            final bool canReconnect =
                !state.isConnected && state.savedDevice != null;
            final String statusText = state.isConnecting
                ? context.l10n.settingsPrinterConnecting
                : (state.isConnected && state.savedDevice != null
                    ? context.l10n.settingsPrinterConnected(
                        state.savedDevice!.displayName,
                      )
                    : (state.savedDevice != null
                        ? context.l10n.settingsPrinterDisconnected(
                            state.savedDevice!.displayName,
                          )
                        : context.l10n.settingsPrinterNone));

            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  AppSheetHeader(
                    title: context.l10n.settingsPrinterSection,
                    subtitle: context.l10n.settingsPrinterPairedHint,
                    trailing: const _SheetCloseButton(),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: AppStatusBadge(
                      label: statusText,
                      tone: state.isConnecting
                          ? AppBadgeTone.primary
                          : (state.isConnected
                              ? AppBadgeTone.success
                              : AppBadgeTone.neutral),
                      showDot: true,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    context.l10n.settingsPrinterPaperWidth.toUpperCase(),
                    style: AppTypography.micro,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  AppSegmentedPill<PrinterPaperWidth>(
                    items: <(PrinterPaperWidth, String)>[
                      (
                        PrinterPaperWidth.mm58,
                        context.l10n.settingsPrinterPaper58,
                      ),
                      (
                        PrinterPaperWidth.mm80,
                        context.l10n.settingsPrinterPaper80,
                      ),
                    ],
                    selected: state.paperWidth,
                    onChanged: (PrinterPaperWidth width) {
                      unawaited(HapticFeedback.selectionClick());
                      context
                          .read<PrinterBloc>()
                          .add(PrinterPaperWidthChanged(width));
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  BlocSelector<SettingsBloc, SettingsState, bool>(
                    selector: (SettingsState s) => s.data.autoPrintReceipt,
                    builder: (BuildContext context, bool autoPrint) {
                      return Material(
                        color: AppColors.background,
                        borderRadius: AppRadius.mdAll,
                        clipBehavior: Clip.antiAlias,
                        child: SwitchListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xxs,
                          ),
                          dense: true,
                          value: autoPrint,
                          onChanged: (bool value) {
                            unawaited(HapticFeedback.selectionClick());
                            context
                                .read<SettingsBloc>()
                                .add(SettingsAutoPrintToggled(value));
                          },
                          title: Text(
                            context.l10n.settingsPrinterAutoPrint,
                            style: AppTypography.bodyMedium.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            context.l10n.settingsPrinterAutoPrintHint,
                            style: AppTypography.label.copyWith(
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (canReconnect) ...<Widget>[
                    FilledButton.icon(
                      onPressed: state.isConnecting
                          ? null
                          : () {
                              unawaited(HapticFeedback.lightImpact());
                              context.read<PrinterBloc>().add(
                                    PrinterConnectRequested(state.savedDevice!),
                                  );
                            },
                      icon: state.isConnecting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.bluetooth_connected_rounded,
                              size: 18,
                            ),
                      label: Text(
                        state.isConnecting
                            ? context.l10n.settingsPrinterConnecting
                            : context.l10n.settingsPrinterReconnect,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    OutlinedButton.icon(
                      onPressed: state.isConnecting
                          ? null
                          : () => PrinterDiscoverySheet.show(context),
                      icon: const Icon(
                        Icons.bluetooth_searching_rounded,
                        size: 18,
                      ),
                      label: Text(context.l10n.settingsPrinterScan),
                    ),
                  ] else
                    FilledButton.icon(
                      onPressed: state.isConnecting
                          ? null
                          : () => PrinterDiscoverySheet.show(context),
                      icon: const Icon(
                        Icons.bluetooth_searching_rounded,
                        size: 18,
                      ),
                      label: Text(context.l10n.settingsPrinterScan),
                    ),
                  if (state.isConnected) ...<Widget>[
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: state.isPrinting
                                ? null
                                : () {
                                    unawaited(HapticFeedback.lightImpact());
                                    final StoreProfile store = context
                                        .read<SettingsBloc>()
                                        .state
                                        .data
                                        .toStoreProfile();
                                    context
                                        .read<PrinterBloc>()
                                        .add(PrinterTestPrintRequested(store));
                                  },
                            icon: state.isPrinting
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.receipt_outlined, size: 18),
                            label: Text(
                              context.l10n.settingsPrinterTestPrint,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.danger,
                            ),
                            onPressed: state.isPrinting
                                ? null
                                : () {
                                    unawaited(HapticFeedback.lightImpact());
                                    context.read<PrinterBloc>().add(
                                          const PrinterDisconnectRequested(),
                                        );
                                  },
                            icon:
                                const Icon(Icons.bluetooth_disabled, size: 18),
                            label: Text(
                              context.l10n.settingsPrinterDisconnect,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class BackupSheet extends StatelessWidget {
  const BackupSheet({super.key});

  Future<void> _importLocalBackup(BuildContext context) async {
    final FilePickerResult? picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: <String>['gz', 'json'],
      withData: false,
    );
    if (picked == null || picked.files.isEmpty || !context.mounted) return;

    final bool confirmed = await AppConfirmDialog.show(
      context,
      title: context.l10n.settingsConfirmRestoreTitle,
      message: context.l10n.settingsConfirmRestoreBody,
      confirmLabel: context.l10n.settingsConfirmRestoreButton,
      isDestructive: true,
      icon: Icons.restore_rounded,
    );
    if (!confirmed || !context.mounted) return;

    final PlatformFile file = picked.files.first;
    if (file.bytes == null && file.path == null) return;

    context.read<BackupBloc>().add(
          BackupLocalImportRequested(
            bytes: file.bytes,
            filePath: file.path,
            fileName: file.name,
          ),
        );
  }

  Future<void> _openCloudBackupsSheet(BuildContext context) async {
    context.read<BackupBloc>().add(const BackupCloudListRequested());
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => BlocProvider<BackupBloc>.value(
        value: context.read<BackupBloc>(),
        child: const CloudBackupsSheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final DateTime? lastBackup =
        context.select((SettingsBloc b) => b.state.data.lastBackupTime);
    final bool isBusy = context.select((BackupBloc b) => b.state.isBusy);
    final bool isReadOnly = LanSyncReader.watchIsClientReadOnly(context);
    final bool supportsCloud = context
        .select((AuthBloc b) => b.state.account?.supportsCloudBackup ?? false);

    return PopScope(
      canPop: !isBusy,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                AppSheetHeader(
                  title: context.l10n.settingsBackupSection,
                  subtitle: lastBackup != null
                      ? context.l10n.settingsLastBackup(
                          AppFormatters.dateTime(lastBackup),
                        )
                      : null,
                  trailing: isBusy ? null : const _SheetCloseButton(),
                ),
                const SizedBox(height: AppSpacing.md),
                if (isReadOnly) ...<Widget>[
                  const LanSyncReadOnlyBanner(),
                  const SizedBox(height: AppSpacing.sm),
                ],
                if (supportsCloud) ...<Widget>[
                  FilledButton.icon(
                    onPressed: isBusy
                        ? null
                        : () {
                            unawaited(HapticFeedback.lightImpact());
                            final String storeName = context
                                .read<SettingsBloc>()
                                .state
                                .data
                                .storeName;
                            context
                                .read<BackupBloc>()
                                .add(BackupCloudUploadRequested(storeName));
                          },
                    icon: isBusy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.cloud_upload_outlined, size: 18),
                    label: Text(context.l10n.settingsBackupCloud),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                AppGroupedSection(
                  dividerIndent: 58,
                  children: <Widget>[
                    if (supportsCloud)
                      AppChevronRow(
                        leadingIcon: Icons.cloud_download_outlined,
                        label: context.l10n.settingsRestoreCloud,
                        subtitle: isReadOnly
                            ? context.l10n.lanSyncReadOnlyBanner
                            : context.l10n.settingsRestoreCloudSubtitle,
                        onTap: (isBusy || isReadOnly)
                            ? null
                            : () => _openCloudBackupsSheet(context),
                      ),
                    AppChevronRow(
                      leadingIcon: Icons.file_download_outlined,
                      label: context.l10n.settingsExportLocal,
                      subtitle: context.l10n.settingsExportLocalSubtitle,
                      onTap: isBusy
                          ? null
                          : () {
                              unawaited(HapticFeedback.lightImpact());
                              final String storeName = context
                                  .read<SettingsBloc>()
                                  .state
                                  .data
                                  .storeName;
                              context
                                  .read<BackupBloc>()
                                  .add(BackupLocalExportRequested(storeName));
                            },
                    ),
                    AppChevronRow(
                      leadingIcon: Icons.file_upload_outlined,
                      label: context.l10n.settingsImportLocal,
                      subtitle: isReadOnly
                          ? context.l10n.lanSyncReadOnlyBanner
                          : context.l10n.settingsImportLocalSubtitle,
                      onTap: (isBusy || isReadOnly)
                          ? null
                          : () => _importLocalBackup(context),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CloudBackupsSheet extends StatelessWidget {
  const CloudBackupsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: BlocBuilder<BackupBloc, BackupState>(
          builder: (BuildContext context, BackupState state) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                AppSheetHeader(
                  title: context.l10n.settingsCloudBackupsTitle,
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      IconButton(
                        tooltip: context.l10n.commonRefresh,
                        visualDensity: VisualDensity.compact,
                        onPressed: state.isLoadingList
                            ? null
                            : () {
                                unawaited(HapticFeedback.lightImpact());
                                context
                                    .read<BackupBloc>()
                                    .add(const BackupCloudListRequested());
                              },
                        icon: const Icon(
                          Icons.refresh_rounded,
                          size: 20,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const _SheetCloseButton(),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.5,
                  ),
                  child: Builder(
                    builder: (BuildContext context) {
                      if (state.isLoadingList) {
                        return const Padding(
                          padding: EdgeInsets.all(AppSpacing.xl),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      if (state.cloudBackups.isEmpty) {
                        final bool hasError = state.failure != null;
                        return AppEmptyState(
                          icon: hasError
                              ? Icons.cloud_off_rounded
                              : Icons.cloud_off_outlined,
                          message: hasError
                              ? context.l10n.settingsCloudBackupsLoadFailed
                              : context.l10n.settingsCloudBackupsEmpty,
                          subtitle: hasError
                              ? state.failure!.toLocalizedMessage(context.l10n)
                              : null,
                          action: OutlinedButton.icon(
                            onPressed: () {
                              unawaited(HapticFeedback.lightImpact());
                              context
                                  .read<BackupBloc>()
                                  .add(const BackupCloudListRequested());
                            },
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: Text(
                              hasError
                                  ? context.l10n.commonRetry
                                  : context.l10n.commonRefresh,
                            ),
                          ),
                        );
                      }
                      return SingleChildScrollView(
                        child: AppGroupedSection(
                          dividerIndent: 62,
                          children: <Widget>[
                            for (final CloudBackupItem item
                                in state.cloudBackups)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: <Widget>[
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: const BoxDecoration(
                                        color: AppColors.primarySoft,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.cloud_done_outlined,
                                        color: AppColors.primary,
                                        size: 18,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            item.fileName,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style:
                                                AppTypography.subtitle.copyWith(
                                              fontSize: 13.5,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            AppFormatters.dateTime(
                                              item.createdAt,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTypography.label.copyWith(
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    FilledButton(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppColors.ink,
                                        foregroundColor: Colors.white,
                                        minimumSize: const Size(0, 36),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
                                        shape: const StadiumBorder(),
                                      ),
                                      onPressed: state.isBusy
                                          ? null
                                          : () async {
                                              final bool ok =
                                                  await AppConfirmDialog.show(
                                                context,
                                                title: context.l10n
                                                    .settingsConfirmRestoreTitle,
                                                message: context.l10n
                                                    .settingsConfirmRestoreBody,
                                                confirmLabel: context.l10n
                                                    .settingsConfirmRestoreButton,
                                                isDestructive: true,
                                                icon: Icons.restore_rounded,
                                              );
                                              if (ok && context.mounted) {
                                                Navigator.of(context).pop();
                                                context.read<BackupBloc>().add(
                                                      BackupCloudRestoreRequested(
                                                        item.id,
                                                      ),
                                                    );
                                              }
                                            },
                                      child: Text(
                                        context
                                            .l10n.settingsConfirmRestoreButton,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
