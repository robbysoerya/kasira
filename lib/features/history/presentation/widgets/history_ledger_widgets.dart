import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/failure_l10n.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/sharing/pos_share_helper.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_sheet_header.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../../../core/widgets/app_summary_row.dart';
import '../../../cashier/domain/entities/cart_item.dart';
import '../../../debts/domain/entities/customer.dart';
import '../../../printer/domain/entities/printer_device.dart';
import '../../../printer/presentation/bloc/printer_bloc.dart';

class HistoryEditorialStat extends StatelessWidget {
  const HistoryEditorialStat({
    required this.label,
    required this.value,
    super.key,
    this.valueColor,
    this.scaleValue = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool scaleValue;

  @override
  Widget build(BuildContext context) {
    final Widget valueText = Text(
      value,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTypography.tabularDigits.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: valueColor ?? AppColors.textPrimary,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.label.copyWith(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        if (scaleValue)
          Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: valueText,
            ),
          )
        else
          valueText,
      ],
    );
  }
}

class HistoryDatePresetChip extends StatelessWidget {
  const HistoryDatePresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primarySoft : AppColors.surfaceSecondary,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          child: Text(
            label,
            maxLines: 1,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class HistorySwissFilterPill extends StatelessWidget {
  const HistorySwissFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.ink : AppColors.surface,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class HistoryDateRangePill extends StatelessWidget {
  const HistoryDateRangePill({
    required this.label,
    required this.isActive,
    required this.onTap,
    super.key,
    this.onClear,
  });

  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isActive ? AppColors.primarySoft : AppColors.surfaceSecondary,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          unawaited(HapticFeedback.selectionClick());
          onTap();
        },
        child: Padding(
          padding: EdgeInsets.fromLTRB(10, 6, onClear != null ? 6 : 10, 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.calendar_today_rounded,
                size: 13,
                color: isActive ? AppColors.primary : AppColors.textSecondary,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isActive ? AppColors.primary : AppColors.textPrimary,
                ),
              ),
              if (onClear != null) ...<Widget>[
                const SizedBox(width: 4),
                InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  onTap: onClear,
                  child: const Padding(
                    padding: EdgeInsets.all(2),
                    child: Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class TransactionLedgerRow extends StatelessWidget {
  const TransactionLedgerRow({
    required this.transaction,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
    super.key,
  });

  final TransactionRecord transaction;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool isDebt = transaction.paymentType == PaymentMethodType.debt;
    final bool isQris = transaction.paymentType == PaymentMethodType.qris;
    final String? customerName = transaction.customerName;

    final BorderRadius radius = BorderRadius.vertical(
      top: isFirst ? const Radius.circular(AppRadius.lg) : Radius.zero,
      bottom: isLast ? const Radius.circular(AppRadius.lg) : Radius.zero,
    );

    final (IconData icon, Color iconColor, Color iconBg) =
        switch (transaction.paymentType) {
      PaymentMethodType.debt => (
          Icons.schedule_rounded,
          AppColors.warning,
          AppColors.warningSoft,
        ),
      PaymentMethodType.qris => (
          Icons.qr_code_2_rounded,
          AppColors.qris,
          AppColors.qrisSoft,
        ),
      PaymentMethodType.cash => (
          Icons.payments_outlined,
          AppColors.success,
          AppColors.successSoft,
        ),
    };

    final List<String> metaParts = <String>[
      AppFormatters.receiptTime(transaction.createdAt),
      context.l10n.historyItemCount(transaction.itemCount),
      if (isDebt && customerName != null && customerName.isNotEmpty)
        customerName,
      if (isDebt && transaction.payment > 0)
        context.l10n.historyDpLabel(
          AppFormatters.currency(transaction.payment),
        ),
    ];

    return Material(
      color: AppColors.surface,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 13,
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 18, color: iconColor),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          AppFormatters.transactionId(transaction.id),
                          style: AppTypography.mono.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (isDebt)
                          AppStatusBadge(
                            label: context.l10n.cashierDebt,
                            tone: AppBadgeTone.warning,
                            compact: true,
                          )
                        else if (isQris)
                          AppStatusBadge(
                            label: context.l10n.cashierQris,
                            tone: AppBadgeTone.info,
                            compact: true,
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      metaParts.join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.label.copyWith(
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                flex: 2,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: <Widget>[
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          AppFormatters.currency(transaction.total),
                          maxLines: 1,
                          style: AppTypography.tabularDigits.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                            color: isDebt
                                ? AppColors.danger
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.textTertiary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DebtPaymentLedgerRow extends StatelessWidget {
  const DebtPaymentLedgerRow({
    required this.payment,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
    super.key,
  });

  final DebtPaymentRecord payment;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.vertical(
      top: isFirst ? const Radius.circular(AppRadius.lg) : Radius.zero,
      bottom: isLast ? const Radius.circular(AppRadius.lg) : Radius.zero,
    );
    final String displayCustomer = payment.customerName?.isNotEmpty == true
        ? payment.customerName!
        : context.l10n.historyDefaultCustomer;

    return Material(
      color: AppColors.surface,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 13,
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: AppColors.successSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 19,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          displayCustomer,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.subtitle.copyWith(fontSize: 14),
                        ),
                        AppStatusBadge(
                          label: context.l10n.historyDebtSettlementBadge,
                          tone: AppBadgeTone.success,
                          compact: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${AppFormatters.receiptTime(payment.createdAt)}${payment.note.isNotEmpty ? ' · "${payment.note}"' : ''}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.label.copyWith(
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                flex: 2,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: <Widget>[
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          '+ ${AppFormatters.currency(payment.amount)}',
                          maxLines: 1,
                          style: AppTypography.tabularDigits.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: 14.5,
                            color: AppColors.success,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.textTertiary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

typedef DebtPaymentReceiptShareCallback = Future<void> Function({
  required String text,
  required String subject,
  Rect? sharePositionOrigin,
});

/// Lifecycle, print & share orchestration for [DebtPaymentDetailSheet]
/// (zero `setState` calls).
mixin DebtPaymentDetailSheetMixin on State<DebtPaymentDetailSheet> {
  @protected
  final ValueNotifier<bool> isSharingNotifier = ValueNotifier<bool>(false);
  @protected
  final ValueNotifier<({String message, bool isError})?> feedbackNotifier =
      ValueNotifier<({String message, bool isError})?>(null);

  @override
  void dispose() {
    isSharingNotifier.dispose();
    feedbackNotifier.dispose();
    super.dispose();
  }

  @protected
  DebtPaymentReceiptData buildReceiptPayload(BuildContext context) {
    final String displayCustomer =
        widget.payment.customerName?.isNotEmpty == true
            ? widget.payment.customerName!
            : context.l10n.historyDefaultCustomer;
    return DebtPaymentReceiptData(
      paymentId: widget.payment.id,
      customerName: displayCustomer,
      amount: widget.payment.amount,
      createdAt: widget.payment.createdAt,
      note: widget.payment.note,
      remainingDebt: widget.remainingDebt,
      transactionId: widget.transactionId,
    );
  }

  @protected
  void handlePrinterFeedback(BuildContext context, PrinterState state) {
    if (state.feedbackType == PrinterFeedbackType.printed) {
      feedbackNotifier.value = (
        message: context.l10n.receiptPrintSuccess,
        isError: false,
      );
    } else if (state.feedbackType == PrinterFeedbackType.error &&
        state.failure != null) {
      feedbackNotifier.value = (
        message: state.failure!.toLocalizedMessage(context.l10n),
        isError: true,
      );
    }
  }

  @protected
  Future<void> handleShare(BuildContext buttonContext) async {
    final StoreProfile? store = widget.storeProfile;
    if (store == null || isSharingNotifier.value) return;
    isSharingNotifier.value = true;
    feedbackNotifier.value = null;
    unawaited(HapticFeedback.lightImpact());

    try {
      final DebtPaymentReceiptData payload = buildReceiptPayload(buttonContext);
      final String text = PosShareHelper.buildDebtPaymentReceiptMessage(
        l10n: buttonContext.l10n,
        payment: payload,
        storeProfile: store,
      );
      final String subject =
          '${buttonContext.l10n.debtReceiptTitle} — ${payload.customerName}';
      final Rect? origin = PosShareHelper.shareOriginFromContext(buttonContext);

      if (widget.onShare != null) {
        await widget.onShare!(
          text: text,
          subject: subject,
          sharePositionOrigin: origin,
        );
      } else {
        await PosShareHelper.shareText(
          text: text,
          subject: subject,
          sharePositionOrigin: origin,
        );
      }
    } on Object {
      if (mounted) {
        feedbackNotifier.value = (
          message: context.l10n.debtReceiptShareFailed,
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        isSharingNotifier.value = false;
      }
    }
  }

  @protected
  void handlePrint(BuildContext context) {
    final StoreProfile? store = widget.storeProfile;
    final PrinterBloc? printerBloc = widget.printerBloc;
    if (store == null || printerBloc == null) return;
    unawaited(HapticFeedback.lightImpact());
    feedbackNotifier.value = null;
    printerBloc.add(
      PrinterDebtPaymentPrintRequested(
        payment: buildReceiptPayload(context),
        store: store,
      ),
    );
  }
}

class DebtPaymentDetailSheet extends StatefulWidget {
  const DebtPaymentDetailSheet({
    required this.payment,
    super.key,
    this.storeProfile,
    this.remainingDebt,
    this.transactionId,
    this.printerBloc,
    this.onShare,
  });

  final DebtPaymentRecord payment;
  final StoreProfile? storeProfile;
  final int? remainingDebt;
  final int? transactionId;
  final PrinterBloc? printerBloc;
  final DebtPaymentReceiptShareCallback? onShare;

  @override
  State<DebtPaymentDetailSheet> createState() => _DebtPaymentDetailSheetState();
}

class _DebtPaymentDetailSheetState extends State<DebtPaymentDetailSheet>
    with DebtPaymentDetailSheetMixin {
  @override
  Widget build(BuildContext context) {
    final DebtPaymentRecord payment = widget.payment;
    final String displayCustomer = payment.customerName?.isNotEmpty == true
        ? payment.customerName!
        : context.l10n.historyDefaultCustomer;
    final bool canShareOrPrint = widget.storeProfile != null;
    final bool canPrint = canShareOrPrint && widget.printerBloc != null;

    final Widget content = Material(
      color: AppColors.surface,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadius.xl),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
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
                title: context.l10n.historyDebtPaymentDetailTitle,
                subtitle: widget.storeProfile != null
                    ? context.l10n.debtReceiptTitle
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
              Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '+ ${AppFormatters.currency(payment.amount)}',
                    style: AppTypography.heroAmount.copyWith(
                      color: AppColors.success,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: AppRadius.mdAll,
                ),
                child: Column(
                  children: <Widget>[
                    _DetailInfoRow(
                      label: context.l10n.historyDefaultCustomer,
                      value: displayCustomer,
                    ),
                    const Divider(height: 18),
                    AppSummaryRow(
                      label: context.l10n.receiptTime,
                      value: AppFormatters.dateTime(payment.createdAt),
                    ),
                    if (widget.transactionId != null) ...<Widget>[
                      const Divider(height: 18),
                      AppSummaryRow(
                        label: context.l10n.receiptNumberLabel,
                        value: AppFormatters.transactionId(
                          widget.transactionId!,
                        ),
                      ),
                    ],
                    if (widget.remainingDebt != null) ...<Widget>[
                      const Divider(height: 18),
                      AppSummaryRow(
                        label: context.l10n.debtReceiptRemaining,
                        value: widget.remainingDebt! <= 0
                            ? context.l10n.debtReceiptPaidOff
                            : AppFormatters.currency(widget.remainingDebt!),
                        isEmphasized: true,
                        valueColor: widget.remainingDebt! <= 0
                            ? AppColors.success
                            : AppColors.danger,
                      ),
                    ],
                    if (payment.note.isNotEmpty) ...<Widget>[
                      const Divider(height: 18),
                      _DetailInfoRow(
                        label: context.l10n.historyPaymentNoteLabel,
                        value: payment.note,
                      ),
                    ],
                  ],
                ),
              ),
              ValueListenableBuilder<({String message, bool isError})?>(
                valueListenable: feedbackNotifier,
                builder: (_, ({String message, bool isError})? fb, _) {
                  if (fb == null) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: fb.isError
                            ? AppColors.dangerSoft
                            : AppColors.successSoft,
                        borderRadius: AppRadius.mdAll,
                      ),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            fb.isError
                                ? Icons.error_outline_rounded
                                : Icons.check_circle_outline_rounded,
                            size: 16,
                            color: fb.isError
                                ? AppColors.danger
                                : AppColors.success,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              fb.message,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.label.copyWith(
                                color: fb.isError
                                    ? AppColors.danger
                                    : AppColors.success,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.md),
              if (canShareOrPrint) ...<Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: ValueListenableBuilder<bool>(
                        valueListenable: isSharingNotifier,
                        builder: (BuildContext btnCtx, bool isSharing, _) {
                          return OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                            ),
                            onPressed: isSharing
                                ? null
                                : () => handleShare(btnCtx),
                            icon: isSharing
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.share_outlined, size: 18),
                            label: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                context.l10n.debtReceiptShareButton,
                                maxLines: 1,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    if (canPrint) ...<Widget>[
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: BlocSelector<PrinterBloc, PrinterState, bool>(
                          selector: (PrinterState s) => s.isPrinting,
                          builder: (BuildContext ctx, bool isPrinting) {
                            return FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.ink,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                              ),
                              onPressed: isPrinting
                                  ? null
                                  : () => handlePrint(ctx),
                              icon: isPrinting
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.print_outlined, size: 18),
                              label: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  context.l10n.debtReceiptPrintButton,
                                  maxLines: 1,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(context.l10n.commonClose),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (widget.printerBloc != null) {
      return BlocListener<PrinterBloc, PrinterState>(
        listenWhen: (PrinterState prev, PrinterState curr) =>
            prev.feedbackNonce != curr.feedbackNonce,
        listener: handlePrinterFeedback,
        child: content,
      );
    }
    return content;
  }
}

class _DetailInfoRow extends StatelessWidget {
  const _DetailInfoRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          flex: 2,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
