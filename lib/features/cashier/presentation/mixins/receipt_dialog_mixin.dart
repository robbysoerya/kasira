import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/failure_l10n.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/sharing/pos_share_helper.dart';
import '../../../../core/widgets/app_confirm_dialog.dart';
import '../../../printer/domain/entities/printer_device.dart';
import '../../../printer/presentation/bloc/printer_bloc.dart';
import '../widgets/receipt_dialog.dart';

enum ReceiptFeedbackTone { info, success, error }

class ReceiptFeedback {
  const ReceiptFeedback({required this.message, required this.tone});

  final String message;
  final ReceiptFeedbackTone tone;
}

/// View lifecycle and action orchestration for [ReceiptDialog]:
/// PNG capture & share, clipboard copy, inline feedback, and printer events
/// (zero `setState` calls).
mixin ReceiptDialogMixin on State<ReceiptDialog> {
  @protected
  final GlobalKey receiptBoundaryKey = GlobalKey();
  @protected
  final ScrollController scrollController = ScrollController();
  @protected
  final ValueNotifier<bool> isSharingNotifier = ValueNotifier<bool>(false);
  @protected
  final ValueNotifier<bool> isVoidingNotifier = ValueNotifier<bool>(false);
  @protected
  final ValueNotifier<ReceiptFeedback?> feedbackNotifier =
      ValueNotifier<ReceiptFeedback?>(null);

  @override
  void dispose() {
    scrollController.dispose();
    isSharingNotifier.dispose();
    isVoidingNotifier.dispose();
    feedbackNotifier.dispose();
    super.dispose();
  }

  @protected
  void showInlineFeedback(String message, ReceiptFeedbackTone tone) {
    if (!mounted) return;
    feedbackNotifier.value = ReceiptFeedback(message: message, tone: tone);
  }

  @protected
  void clearInlineFeedback() {
    if (!mounted) return;
    feedbackNotifier.value = null;
  }

  @protected
  void copyTransactionId(BuildContext context) {
    unawaited(HapticFeedback.selectionClick());
    final String txnId = AppFormatters.transactionId(
      widget.receipt.transactionId,
    );
    unawaited(Clipboard.setData(ClipboardData(text: txnId)));
    showInlineFeedback(
      context.l10n.receiptTxnIdCopied,
      ReceiptFeedbackTone.info,
    );
  }

  @protected
  void handlePrinterFeedback(BuildContext context, PrinterState state) {
    switch (state.feedbackType) {
      case PrinterFeedbackType.printed:
        showInlineFeedback(
          context.l10n.receiptPrintSuccess,
          ReceiptFeedbackTone.success,
        );
      case PrinterFeedbackType.error:
        final failure = state.failure;
        if (failure != null) {
          showInlineFeedback(
            failure.toLocalizedMessage(context.l10n),
            ReceiptFeedbackTone.error,
          );
        }
      case PrinterFeedbackType.connected:
      case PrinterFeedbackType.disconnected:
      case PrinterFeedbackType.none:
        break;
    }
  }

  @protected
  Future<void> handleShare(BuildContext buttonContext) async {
    if (isSharingNotifier.value) return;
    isSharingNotifier.value = true;
    feedbackNotifier.value = null;
    unawaited(HapticFeedback.lightImpact());

    try {
      final Rect? shareOrigin =
          PosShareHelper.shareOriginFromContext(buttonContext);
      final Uint8List? pngBytes = await PosShareHelper.captureBoundaryToPng(
        receiptBoundaryKey,
      );
      if (pngBytes == null || !mounted) {
        if (mounted) {
          showInlineFeedback(
            context.l10n.receiptShareFailed,
            ReceiptFeedbackTone.error,
          );
        }
        return;
      }

      final String txnCode = widget.receipt.transactionId
          .toString()
          .padLeft(6, '0');
      final String fileName = 'struk_$txnCode.png';
      final String caption = PosShareHelper.buildReceiptShareCaption(
        l10n: context.l10n,
        receipt: widget.receipt,
        storeProfile: widget.storeProfile,
      );

      if (widget.onShareReceipt != null) {
        await widget.onShareReceipt!(
          bytes: pngBytes,
          fileName: fileName,
          caption: caption,
          sharePositionOrigin: shareOrigin,
        );
      } else {
        await PosShareHelper.sharePngBytes(
          bytes: pngBytes,
          fileName: fileName,
          text: caption,
          subject: caption,
          sharePositionOrigin: shareOrigin,
        );
      }
    } on Object {
      if (mounted) {
        showInlineFeedback(
          context.l10n.receiptShareFailed,
          ReceiptFeedbackTone.error,
        );
      }
    } finally {
      if (mounted) {
        isSharingNotifier.value = false;
      }
    }
  }

  @protected
  Future<void> handleVoidTransaction(BuildContext context) async {
    final ReceiptVoidCallback? callback = widget.onVoidTransaction;
    if (callback == null || isVoidingNotifier.value) return;

    final String txnId = AppFormatters.transactionId(
      widget.receipt.transactionId,
    );
    final StringBuffer body = StringBuffer(context.l10n.receiptVoidConfirmBody);
    if (widget.receipt.paymentType == PaymentMethodType.debt) {
      body
        ..write('\n\n')
        ..write(context.l10n.receiptVoidConfirmDebtNote);
    }
    body
      ..write('\n\n')
      ..write(context.l10n.commonActionCannotBeUndone);

    final bool confirmed = await AppConfirmDialog.show(
      context,
      title: context.l10n.receiptVoidConfirmTitle(txnId),
      message: body.toString(),
      confirmLabel: context.l10n.receiptVoidConfirmButton,
      isDestructive: true,
      icon: Icons.cancel_outlined,
    );
    if (!confirmed || !mounted) return;

    isVoidingNotifier.value = true;
    feedbackNotifier.value = null;
    unawaited(HapticFeedback.mediumImpact());

    try {
      final bool success = await callback();
      if (!mounted) return;
      if (success) {
        Navigator.of(this.context).pop();
      } else {
        showInlineFeedback(
          this.context.l10n.receiptVoidFailed,
          ReceiptFeedbackTone.error,
        );
      }
    } on Object {
      if (mounted) {
        showInlineFeedback(
          this.context.l10n.receiptVoidFailed,
          ReceiptFeedbackTone.error,
        );
      }
    } finally {
      if (mounted) {
        isVoidingNotifier.value = false;
      }
    }
  }
}
