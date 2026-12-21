import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/sharing/pos_share_helper.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_sheet_header.dart';
import '../../../../core/widgets/app_summary_row.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../domain/entities/customer.dart';
import '../pages/debts_page.dart';

class AddCustomerDialog extends StatefulWidget {
  const AddCustomerDialog({super.key, this.initialCustomer});

  final Customer? initialCustomer;

  @override
  State<AddCustomerDialog> createState() => _AddCustomerDialogState();
}

class _AddCustomerDialogState extends State<AddCustomerDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  final ValueNotifier<String?> _nameErrorNotifier = ValueNotifier<String?>(null);

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.initialCustomer?.name ?? '',
    );
    _phoneController = TextEditingController(
      text: widget.initialCustomer?.phone ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _nameErrorNotifier.dispose();
    super.dispose();
  }

  void _submit() {
    final String name = _nameController.text.trim();
    if (name.isEmpty) {
      _nameErrorNotifier.value = context.l10n.commonRequiredField;
      return;
    }
    Navigator.of(context).pop((name, _phoneController.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final bool isEditing = widget.initialCustomer != null;
    return AlertDialog(
      title: Text(
        isEditing
            ? context.l10n.debtsEditCustomerTitle
            : context.l10n.debtsAddCustomer,
      ),
      content: SizedBox(
        width: context.screen.dialogMaxWidth.clamp(280.0, 420.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ValueListenableBuilder<String?>(
                valueListenable: _nameErrorNotifier,
                builder: (_, String? error, _) {
                  return TextField(
                    controller: _nameController,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => _nameErrorNotifier.value = null,
                    decoration: InputDecoration(
                      labelText: '${context.l10n.debtsCustomerNameLabel} *',
                      errorText: error,
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: context.l10n.debtsCustomerPhoneLabel,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(context.l10n.commonSave),
        ),
      ],
    );
  }
}

class DebtPaymentDialog extends StatefulWidget {
  const DebtPaymentDialog({
    required this.title,
    required this.maxAmount,
    super.key,
    this.helperHint,
  });

  final String title;
  final int maxAmount;
  final String? helperHint;

  @override
  State<DebtPaymentDialog> createState() => _DebtPaymentDialogState();
}

class _DebtPaymentDialogState extends State<DebtPaymentDialog> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final ValueNotifier<String?> _amountErrorNotifier =
      ValueNotifier<String?>(null);

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    _amountErrorNotifier.dispose();
    super.dispose();
  }

  void _applyPercentage(int pct) {
    unawaited(HapticFeedback.selectionClick());
    final int val =
        pct == 100 ? widget.maxAmount : (widget.maxAmount * pct / 100).round();
    final String text = val.toString();
    _amountController
      ..text = text
      ..selection = TextSelection.collapsed(offset: text.length);
    _amountErrorNotifier.value = null;
  }

  void _submit() {
    final int amount = AppFormatters.parseDigits(_amountController.text);
    if (amount <= 0) {
      _amountErrorNotifier.value = context.l10n.debtsAmountInvalid;
      return;
    }
    if (amount > widget.maxAmount) {
      _amountErrorNotifier.value = context.l10n.debtsAmountExceeds(
        AppFormatters.currency(widget.maxAmount),
      );
      return;
    }
    Navigator.of(context).pop((amount, _noteController.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: context.screen.dialogMaxWidth.clamp(280.0, 440.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.dangerSoft,
                  borderRadius: AppRadius.mdAll,
                ),
                child: AppSummaryRow(
                  label: context.l10n.debtsRemaining,
                  value: AppFormatters.currency(widget.maxAmount),
                  isEmphasized: true,
                  labelColor: AppColors.danger,
                  valueColor: AppColors.danger,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              ValueListenableBuilder<String?>(
                valueListenable: _amountErrorNotifier,
                builder: (_, String? error, _) {
                  return TextField(
                    controller: _amountController,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => _amountErrorNotifier.value = null,
                    decoration: InputDecoration(
                      labelText: '${context.l10n.debtsPaymentAmountLabel} *',
                      errorText: error,
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.xs),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _amountController,
                builder: (_, TextEditingValue value, _) {
                  final int entered = AppFormatters.parseDigits(value.text);
                  final int remainingAfter = widget.maxAmount - entered;
                  final bool showPreview =
                      entered > 0 && entered <= widget.maxAmount;

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          for (final int pct in <int>[25, 50, 75, 100]) ...<Widget>[
                            Expanded(
                              child: Builder(
                                builder: (_) {
                                  final int targetVal = pct == 100
                                      ? widget.maxAmount
                                      : (widget.maxAmount * pct / 100).round();
                                  final bool isSelected =
                                      entered > 0 && entered == targetVal;
                                  final Color bg = isSelected
                                      ? AppColors.ink
                                      : (pct == 100
                                          ? AppColors.primarySoft
                                          : AppColors.surfaceSecondary);
                                  final Color fg = isSelected
                                      ? Colors.white
                                      : (pct == 100
                                          ? AppColors.primary
                                          : AppColors.textPrimary);

                                  return Material(
                                    color: bg,
                                    borderRadius: AppRadius.smAll,
                                    clipBehavior: Clip.antiAlias,
                                    child: InkWell(
                                      onTap: () => _applyPercentage(pct),
                                      child: Container(
                                        height: 36,
                                        alignment: Alignment.center,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                        ),
                                        child: Text(
                                          pct == 100
                                              ? context.l10n.debtsStatusPaid
                                              : '$pct%',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: fg,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            if (pct != 100) const SizedBox(width: 6),
                          ],
                        ],
                      ),
                      if (showPreview) ...<Widget>[
                        const SizedBox(height: AppSpacing.xs),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: remainingAfter == 0
                                ? AppColors.successSoft
                                : AppColors.background,
                            borderRadius: AppRadius.smAll,
                          ),
                          child: AppSummaryRow(
                            label: context.l10n.debtsRemainingAfterPay,
                            value: remainingAfter == 0
                                ? context.l10n.debtsWillBePaidOff
                                : AppFormatters.currency(remainingAfter),
                            isEmphasized: remainingAfter == 0,
                            labelColor: remainingAfter == 0
                                ? AppColors.success
                                : AppColors.textSecondary,
                            valueColor: remainingAfter == 0
                                ? AppColors.success
                                : AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _noteController,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: context.l10n.debtsNoteOptional,
                ),
              ),
              if (widget.helperHint != null) ...<Widget>[
                const SizedBox(height: 10),
                Text(
                  widget.helperHint!,
                  style: AppTypography.label.copyWith(
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: <Widget>[
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(context.l10n.debtsConfirmPay),
        ),
      ],
    );
  }
}

class DebtReminderSheet extends StatelessWidget {
  const DebtReminderSheet({
    required this.customerName,
    required this.message,
    super.key,
    this.onShare,
  });

  final String customerName;
  final String message;
  final DebtReminderShareCallback? onShare;

  Future<void> _copyMessage(BuildContext context) async {
    unawaited(HapticFeedback.selectionClick());
    await Clipboard.setData(ClipboardData(text: message));
    if (!context.mounted) return;
    Navigator.of(context).pop();
    AppToast.show(
      context,
      context.l10n.debtsReminderCopied,
      type: ToastType.success,
    );
  }

  Future<void> _shareMessage(BuildContext buttonContext) async {
    unawaited(HapticFeedback.lightImpact());
    final Rect? shareOrigin =
        PosShareHelper.shareOriginFromContext(buttonContext);
    final String subject =
        '${buttonContext.l10n.debtsReminderSheetTitle} — $customerName';
    if (onShare != null) {
      await onShare!(
        text: message,
        subject: subject,
        sharePositionOrigin: shareOrigin,
      );
    } else {
      await PosShareHelper.shareText(
        text: message,
        subject: subject,
        sharePositionOrigin: shareOrigin,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadius.xl),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xs,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AppSheetHeader(
                title: context.l10n.debtsReminderSheetTitle,
                subtitle: context.l10n.debtsReminderSheetSubtitle,
              ),
              const SizedBox(height: AppSpacing.md),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.42,
                ),
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      message,
                      style: AppTypography.bodyMedium.copyWith(
                        fontSize: 13.5,
                        height: 1.45,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      onPressed: () => _copyMessage(context),
                      icon: const Icon(Icons.copy_rounded, size: 17),
                      label: Text(
                        context.l10n.debtsReminderCopy,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Builder(
                      builder: (BuildContext btnCtx) {
                        return FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.ink,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          onPressed: () => _shareMessage(btnCtx),
                          icon: const Icon(Icons.share_outlined, size: 17),
                          label: Text(
                            context.l10n.debtsReminderShare,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
