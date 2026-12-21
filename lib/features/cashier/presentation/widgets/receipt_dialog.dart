import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../../../core/widgets/app_summary_row.dart';
import '../../../lan_sync/presentation/widgets/lan_sync_status_widgets.dart';
import '../../../printer/domain/entities/printer_device.dart';
import '../../../printer/presentation/bloc/printer_bloc.dart';
import '../mixins/receipt_dialog_mixin.dart';

typedef ReceiptShareCallback = Future<void> Function({
  required Uint8List bytes,
  required String fileName,
  required String caption,
  Rect? sharePositionOrigin,
});

typedef ReceiptVoidCallback = Future<bool> Function();

/// Transaction confirmation / reprint dialog with Bluetooth thermal printing,
/// 1-tap PNG digital receipt sharing (WhatsApp / OS share sheet), and optional
/// guarded transaction voiding when opened from History.
///
/// Action handlers & lifecycle live in [ReceiptDialogMixin] (zero `setState`).
class ReceiptDialog extends StatefulWidget {
  const ReceiptDialog({
    required this.receipt,
    required this.storeProfile,
    required this.title,
    super.key,
    this.isReprint = false,
    this.onShareReceipt,
    this.onVoidTransaction,
  });

  final ReceiptData receipt;
  final StoreProfile storeProfile;
  final String title;
  final bool isReprint;
  final ReceiptShareCallback? onShareReceipt;
  final ReceiptVoidCallback? onVoidTransaction;

  static Future<void> show(
    BuildContext context, {
    required ReceiptData receipt,
    required StoreProfile storeProfile,
    required String title,
    bool isReprint = false,
    ReceiptShareCallback? onShareReceipt,
    ReceiptVoidCallback? onVoidTransaction,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => BlocProvider<PrinterBloc>.value(
        value: context.read<PrinterBloc>(),
        child: ReceiptDialog(
          receipt: receipt,
          storeProfile: storeProfile,
          title: title,
          isReprint: isReprint,
          onShareReceipt: onShareReceipt,
          onVoidTransaction: onVoidTransaction,
        ),
      ),
    );
  }

  @override
  State<ReceiptDialog> createState() => _ReceiptDialogState();
}

class _ReceiptDialogState extends State<ReceiptDialog> with ReceiptDialogMixin {
  @override
  Widget build(BuildContext context) {
    final ReceiptData receipt = widget.receipt;
    final StoreProfile store = widget.storeProfile;
    final String storeName = store.name.trim().isNotEmpty
        ? store.name.trim()
        : context.l10n.appTitle;
    final String receiptFooter = store.receiptFooter.trim().isNotEmpty
        ? store.receiptFooter.trim()
        : context.l10n.receiptDefaultFooter;
    final String trimmedCustomer = (receipt.customerName ?? '').trim();
    final int totalUnits = receipt.items.fold<int>(
      0,
      (int sum, ReceiptLineItem item) => sum + item.qty,
    );

    final (IconData heroIcon, Color heroColor, Color heroBg) =
        switch (receipt.paymentType) {
      PaymentMethodType.debt => (
          Icons.account_balance_wallet_rounded,
          AppColors.warning,
          AppColors.warningSoft,
        ),
      PaymentMethodType.qris => (
          Icons.qr_code_2_rounded,
          AppColors.qris,
          AppColors.qrisSoft,
        ),
      PaymentMethodType.cash => (
          Icons.check_rounded,
          AppColors.success,
          AppColors.successSoft,
        ),
    };

    final (String stampLabel, AppBadgeTone stampTone) =
        switch (receipt.paymentType) {
      PaymentMethodType.debt => (
          trimmedCustomer.isNotEmpty
              ? '${context.l10n.cashierDebt} · $trimmedCustomer'
              : context.l10n.cashierDebt,
          AppBadgeTone.danger,
        ),
      PaymentMethodType.qris => (
          '${context.l10n.cashierQris} · ${context.l10n.receiptPaidFull}',
          AppBadgeTone.info,
        ),
      PaymentMethodType.cash => (
          '${context.l10n.cashierCash} · ${context.l10n.receiptPaidFull}',
          AppBadgeTone.success,
        ),
    };

    return BlocListener<PrinterBloc, PrinterState>(
      listenWhen: (PrinterState prev, PrinterState curr) =>
          prev.feedbackNonce != curr.feedbackNonce,
      listener: handlePrinterFeedback,
      child: Dialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.xlAll),
        insetPadding: EdgeInsets.symmetric(
          horizontal: context.screen.horizontalPadding,
          vertical: 20,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: context.screen.dialogMaxWidth.clamp(300.0, 440.0),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Compact header bar with status icon + title + fast close button
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 10, 10),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: heroBg,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(heroIcon, color: heroColor, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.headline.copyWith(fontSize: 16.5),
                      ),
                    ),
                    IconButton(
                      tooltip: context.l10n.commonClose,
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints.tightFor(
                        width: 40,
                        height: 40,
                      ),
                      padding: EdgeInsets.zero,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              // Pinned key-outcome strip for fresh checkouts (no scrolling to see change)
              if (!widget.isReprint) ...<Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: _CheckoutOutcomeStrip(receipt: receipt),
                ),
              ],

              // Scrollable paper-on-tray digital receipt card
              Flexible(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: AppRadius.lgAll,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Scrollbar(
                    controller: scrollController,
                    child: SingleChildScrollView(
                      controller: scrollController,
                      padding: const EdgeInsets.all(10),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: AppRadius.mdAll,
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: AppRadius.mdAll,
                          child: RepaintBoundary(
                            key: receiptBoundaryKey,
                            child: ColoredBox(
                              color: AppColors.surface,
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: <Widget>[
                                    Text(
                                      storeName,
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.headline.copyWith(
                                        fontSize: 16,
                                      ),
                                    ),
                                    if (store.address
                                        .trim()
                                        .isNotEmpty) ...<Widget>[
                                      const SizedBox(height: 2),
                                      Text(
                                        store.address.trim(),
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.label.copyWith(
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ],
                                    if (store.phone
                                        .trim()
                                        .isNotEmpty) ...<Widget>[
                                      const SizedBox(height: 2),
                                      Text(
                                        store.phone.trim(),
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.label.copyWith(
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 8),
                                    Center(
                                      child: GestureDetector(
                                        onTap: () => copyTransactionId(context),
                                        child: Text(
                                          AppFormatters.transactionId(
                                            receipt.transactionId,
                                          ),
                                          style: AppTypography.mono.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Center(
                                      child: AppStatusBadge(
                                        label: stampLabel,
                                        tone: stampTone,
                                        compact: true,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    AppSummaryRow(
                                      label: context.l10n.receiptTime,
                                      value: AppFormatters.dateTime(
                                        receipt.createdAt,
                                      ),
                                      valueFontSize: 12.5,
                                    ),
                                    if (receipt.items.isNotEmpty) ...<Widget>[
                                      const Padding(
                                        padding:
                                            EdgeInsets.symmetric(vertical: 10),
                                        child: _DashedDivider(),
                                      ),
                                      Text(
                                        '${context.l10n.historyItemCount(receipt.items.length)} · ${context.l10n.cashierTotalUnits(totalUnits)}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.label.copyWith(
                                          fontSize: 11.5,
                                          color: AppColors.textTertiary,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      for (final ReceiptLineItem item
                                          in receipt.items) ...<Widget>[
                                        _ReceiptLineItemRow(item: item),
                                        const SizedBox(height: 8),
                                      ],
                                    ],
                                    const Padding(
                                      padding:
                                          EdgeInsets.symmetric(vertical: 8),
                                      child: _DashedDivider(),
                                    ),
                                    AppSummaryRow(
                                      label: context.l10n.cashierTotal,
                                      value:
                                          AppFormatters.currency(receipt.total),
                                      isEmphasized: true,
                                      valueFontSize: 17,
                                    ),
                                    const SizedBox(height: 6),
                                    if (receipt.paymentType ==
                                        PaymentMethodType.debt) ...<Widget>[
                                      if (receipt.payment > 0) ...<Widget>[
                                        AppSummaryRow(
                                          label:
                                              context.l10n.cashierDownPayment,
                                          value: AppFormatters.currency(
                                            receipt.payment,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                      ],
                                      AppSummaryRow(
                                        label: context.l10n.debtsRemaining,
                                        value: AppFormatters.currency(
                                          receipt.remainingDebt,
                                        ),
                                        valueColor: AppColors.danger,
                                        isEmphasized: true,
                                      ),
                                    ] else if (receipt.paymentType ==
                                        PaymentMethodType.qris) ...<Widget>[
                                      AppSummaryRow(
                                        label: context.l10n.receiptMethod,
                                        value: context.l10n.cashierQris,
                                        valueColor: AppColors.qris,
                                        isEmphasized: true,
                                      ),
                                      const SizedBox(height: 4),
                                      AppSummaryRow(
                                        label: context.l10n.receiptPaidFull,
                                        value: AppFormatters.currency(
                                          receipt.total,
                                        ),
                                        valueColor: AppColors.success,
                                        isEmphasized: true,
                                      ),
                                    ] else ...<Widget>[
                                      AppSummaryRow(
                                        label: context.l10n.cashierPay,
                                        value: AppFormatters.currency(
                                          receipt.payment,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      AppSummaryRow(
                                        label: context.l10n.cashierChange,
                                        value: AppFormatters.currency(
                                          receipt.change,
                                        ),
                                        valueColor: AppColors.primary,
                                        isEmphasized: true,
                                      ),
                                    ],
                                    const Padding(
                                      padding:
                                          EdgeInsets.symmetric(vertical: 10),
                                      child: _DashedDivider(),
                                    ),
                                    Text(
                                      receiptFooter,
                                      textAlign: TextAlign.center,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.mono.copyWith(
                                        fontSize: 11.5,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Inline feedback banner (visible directly inside dialog)
              ValueListenableBuilder<ReceiptFeedback?>(
                valueListenable: feedbackNotifier,
                builder: (_, ReceiptFeedback? feedback, _) {
                  if (feedback == null) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: _InlineFeedbackBanner(
                      feedback: feedback,
                      onDismiss: clearInlineFeedback,
                    ),
                  );
                },
              ),

              // Pinned action footer: Share PNG + Thermal Print row, then Done/Close
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: ValueListenableBuilder<bool>(
                            valueListenable: isSharingNotifier,
                            builder:
                                (BuildContext btnCtx, bool isSharing, _) {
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
                                    : const Icon(
                                        Icons.share_outlined,
                                        size: 18,
                                      ),
                                label: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    context.l10n.receiptShare,
                                    maxLines: 1,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: BlocSelector<PrinterBloc, PrinterState,
                              ({bool isPrinting, bool isConnected})>(
                            selector: (PrinterState s) => (
                              isPrinting: s.isPrinting,
                              isConnected: s.isConnected,
                            ),
                            builder: (
                              BuildContext context,
                              ({bool isPrinting, bool isConnected}) printer,
                            ) {
                              return OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                ),
                                onPressed: printer.isPrinting
                                    ? null
                                    : () {
                                        unawaited(HapticFeedback.lightImpact());
                                        clearInlineFeedback();
                                        context.read<PrinterBloc>().add(
                                              PrinterReceiptPrintRequested(
                                                receipt: receipt,
                                                store: store,
                                              ),
                                            );
                                      },
                                icon: printer.isPrinting
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : _PrinterActionIcon(
                                        isConnected: printer.isConnected ||
                                            LanSyncReader.watchCanPrintViaHost(
                                              context,
                                            ),
                                      ),
                                label: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    widget.isReprint
                                        ? context.l10n.receiptReprint
                                        : context.l10n.receiptPrint,
                                    maxLines: 1,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.ink,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(
                        widget.isReprint
                            ? context.l10n.commonClose
                            : context.l10n.commonDone,
                      ),
                    ),
                    if (widget.isReprint &&
                        widget.onVoidTransaction != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.xxs),
                      ValueListenableBuilder<bool>(
                        valueListenable: isVoidingNotifier,
                        builder: (BuildContext btnCtx, bool isVoiding, _) {
                          return TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.danger,
                              minimumSize: const Size(0, 40),
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                              ),
                            ),
                            onPressed: isVoiding
                                ? null
                                : () => handleVoidTransaction(btnCtx),
                            icon: isVoiding
                                ? const SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.danger,
                                    ),
                                  )
                                : const Icon(Icons.cancel_outlined, size: 17),
                            label: Text(
                              context.l10n.receiptVoidTransaction,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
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

class _CheckoutOutcomeStrip extends StatelessWidget {
  const _CheckoutOutcomeStrip({required this.receipt});

  final ReceiptData receipt;

  @override
  Widget build(BuildContext context) {
    final (String label, String value, Color bg, Color fg) =
        switch (receipt.paymentType) {
      PaymentMethodType.cash when receipt.change > 0 => (
          context.l10n.cashierChange,
          AppFormatters.currency(receipt.change),
          AppColors.primarySoft,
          AppColors.primary,
        ),
      PaymentMethodType.cash => (
          context.l10n.cashierExactCash,
          AppFormatters.currency(receipt.total),
          AppColors.successSoft,
          AppColors.success,
        ),
      PaymentMethodType.qris => (
          '${context.l10n.cashierQris} · ${context.l10n.receiptPaidFull}',
          AppFormatters.currency(receipt.total),
          AppColors.qrisSoft,
          AppColors.qris,
        ),
      PaymentMethodType.debt => (
          context.l10n.debtsRemaining,
          AppFormatters.currency(receipt.remainingDebt),
          AppColors.dangerSoft,
          AppColors.danger,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.subtitle.copyWith(
                fontSize: 13,
                color: fg,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            flex: 2,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                value,
                maxLines: 1,
                style: AppTypography.tabularDigits.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineFeedbackBanner extends StatelessWidget {
  const _InlineFeedbackBanner({
    required this.feedback,
    required this.onDismiss,
  });

  final ReceiptFeedback feedback;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, IconData icon) = switch (feedback.tone) {
      ReceiptFeedbackTone.success => (
          AppColors.successSoft,
          AppColors.success,
          Icons.check_circle_rounded,
        ),
      ReceiptFeedbackTone.error => (
          AppColors.dangerSoft,
          AppColors.danger,
          Icons.error_outline_rounded,
        ),
      ReceiptFeedbackTone.info => (
          AppColors.primarySoft,
          AppColors.primary,
          Icons.info_outline_rounded,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              feedback.message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.label.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onDismiss,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Icon(Icons.close_rounded, size: 15, color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrinterActionIcon extends StatelessWidget {
  const _PrinterActionIcon({required this.isConnected});

  final bool isConnected;

  @override
  Widget build(BuildContext context) {
    if (!isConnected) {
      return const Icon(Icons.print_outlined, size: 18);
    }
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        const Icon(Icons.print_outlined, size: 18),
        Positioned(
          right: -2,
          top: -2,
          child: Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: AppColors.success,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.surface, width: 1.2),
            ),
          ),
        ),
      ],
    );
  }
}

class _ReceiptLineItemRow extends StatelessWidget {
  const _ReceiptLineItemRow({required this.item});

  final ReceiptLineItem item;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, BoxConstraints constraints) {
        final double maxPriceWidth = constraints.maxWidth * 0.42;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    item.name,
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.qty} × ${AppFormatters.currency(item.price)}',
                    style: AppTypography.label.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxPriceWidth),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  AppFormatters.currency(item.subtotal),
                  maxLines: 1,
                  textAlign: TextAlign.end,
                  style: AppTypography.tabularDigits.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (_, BoxConstraints constraints) {
        final int dashCount = (constraints.maxWidth / 9).floor().clamp(8, 60);
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List<Widget>.generate(
            dashCount,
            (_) => Container(
              width: 5,
              height: 1,
              color: AppColors.borderStrong,
            ),
          ),
        );
      },
    );
  }
}
