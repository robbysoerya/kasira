import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../features/debts/domain/entities/customer.dart';
import '../../features/printer/domain/entities/printer_device.dart';
import '../../l10n/generated/app_localizations.dart';
import '../formatting/formatters.dart';

/// Shared utility for capturing receipts as crisp PNGs and formatting /
/// sharing WhatsApp-ready debt payment reminders via the native OS share sheet.
abstract final class PosShareHelper {
  /// Computes a crisp yet memory-safe capture [pixelRatio] so very tall
  /// receipts (e.g. 30+ line items) never allocate oversized GPU textures.
  static double computeSafeCapturePixelRatio(
    Size logicalSize, {
    double targetPixelRatio = 3.0,
    double maxDimensionPx = 3200.0,
  }) {
    final double maxSide = math.max(logicalSize.width, logicalSize.height);
    if (maxSide <= 0) return targetPixelRatio;
    final double projected = maxSide * targetPixelRatio;
    if (projected <= maxDimensionPx) return targetPixelRatio;
    return (maxDimensionPx / maxSide).clamp(1.0, targetPixelRatio);
  }

  /// Captures a [RepaintBoundary] identified by [boundaryKey] into PNG bytes.
  static Future<Uint8List?> captureBoundaryToPng(
    GlobalKey boundaryKey, {
    double pixelRatio = 3.0,
    double maxDimensionPx = 3200.0,
  }) async {
    final RenderObject? renderObject =
        boundaryKey.currentContext?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) return null;

    final double effectiveRatio = computeSafeCapturePixelRatio(
      renderObject.size,
      targetPixelRatio: pixelRatio,
      maxDimensionPx: maxDimensionPx,
    );
    final ui.Image image =
        await renderObject.toImage(pixelRatio: effectiveRatio);
    try {
      final ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      return byteData?.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  /// Resolves the screen rectangle of [context] for iPad/tablet share popovers.
  static Rect? shareOriginFromContext(BuildContext context) {
    final RenderObject? renderObject = context.findRenderObject();
    if (renderObject is RenderBox && renderObject.hasSize) {
      final Offset origin = renderObject.localToGlobal(Offset.zero);
      return origin & renderObject.size;
    }
    return null;
  }

  /// Writes [bytes] to a temporary PNG file and opens the OS share sheet.
  static Future<void> sharePngBytes({
    required Uint8List bytes,
    required String fileName,
    String? text,
    String? subject,
    Rect? sharePositionOrigin,
  }) async {
    final Directory tempDir = await getTemporaryDirectory();
    final File file = File(p.join(tempDir.path, fileName));
    await file.writeAsBytes(bytes, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(file.path, mimeType: 'image/png')],
        text: text,
        subject: subject,
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
  }

  /// Opens the native OS share sheet with plain [text] (e.g. WhatsApp reminder).
  static Future<void> shareText({
    required String text,
    String? subject,
    Rect? sharePositionOrigin,
  }) async {
    await SharePlus.instance.share(
      ShareParams(
        text: text,
        subject: subject,
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
  }

  /// Formats a concise caption accompanying a shared digital receipt image.
  static String buildReceiptShareCaption({
    required AppLocalizations l10n,
    required ReceiptData receipt,
    required StoreProfile storeProfile,
  }) {
    final String storeName = storeProfile.name.trim().isNotEmpty
        ? storeProfile.name.trim()
        : l10n.appTitle;
    return l10n.receiptShareCaption(
      AppFormatters.transactionId(receipt.transactionId),
      storeName,
      AppFormatters.currency(receipt.total),
    );
  }

  /// Formats a polite, WhatsApp-ready payment reminder listing unpaid bills.
  static String buildDebtReminderMessage({
    required AppLocalizations l10n,
    required Customer customer,
    required List<Debt> unpaidDebts,
    required int totalOutstanding,
    required StoreProfile storeProfile,
    int maxListedBills = 8,
  }) {
    final String storeName = storeProfile.name.trim().isNotEmpty
        ? storeProfile.name.trim()
        : l10n.appTitle;
    final StringBuffer buffer = StringBuffer()
      ..writeln(l10n.debtsReminderGreeting(customer.name))
      ..writeln()
      ..writeln(l10n.debtsReminderIntro(storeName))
      ..writeln();

    final List<Debt> visibleBills =
        unpaidDebts.take(maxListedBills).toList(growable: false);
    for (final Debt debt in visibleBills) {
      final String txnId = AppFormatters.transactionId(debt.transactionId);
      final String date = AppFormatters.date(debt.createdAt);
      final String remaining = AppFormatters.currency(debt.remainingAmount);
      buffer.writeln('• $date ($txnId): $remaining');
    }

    final int hiddenCount = unpaidDebts.length - visibleBills.length;
    if (hiddenCount > 0) {
      buffer.writeln(l10n.debtsReminderMoreBills(hiddenCount));
    }

    buffer
      ..writeln()
      ..writeln('*${l10n.debtsReminderTotalLine(AppFormatters.currency(totalOutstanding))}*')
      ..writeln()
      ..writeln(l10n.debtsReminderClosing)
      ..write(storeName);

    if (storeProfile.phone.trim().isNotEmpty) {
      buffer.write(' (${storeProfile.phone.trim()})');
    }

    return buffer.toString();
  }

  /// Formats a concise WhatsApp-ready daily / period cashier closing summary.
  static String buildClosingReportMessage({
    required AppLocalizations l10n,
    required ClosingReportData report,
    required StoreProfile storeProfile,
  }) {
    final String storeName = storeProfile.name.trim().isNotEmpty
        ? storeProfile.name.trim()
        : l10n.appTitle;

    final StringBuffer buffer = StringBuffer()
      ..writeln('*${l10n.historyClosingTitle.toUpperCase()} — $storeName*')
      ..writeln(
        '${report.periodLabel} · ${l10n.historyTransactionCount(report.transactionCount)}',
      )
      ..writeln()
      ..writeln('*${l10n.historyClosingPaymentBreakdown}*')
      ..writeln(
        '• ${l10n.historyClosingCashSales(report.cashCount)}: ${AppFormatters.currency(report.cashRevenue)}',
      )
      ..writeln(
        '• ${l10n.historyClosingQrisSales(report.qrisCount)}: ${AppFormatters.currency(report.qrisRevenue)}',
      )
      ..writeln(
        '• ${l10n.historyClosingDebtPayments}: ${AppFormatters.currency(report.debtPaymentsCollected)}',
      )
      ..writeln(
        '*${l10n.historyRevenue}: ${AppFormatters.currency(report.totalRevenue)}*',
      )
      ..writeln()
      ..writeln(
        '*${l10n.historyClosingExpectedCash}: ${AppFormatters.currency(report.expectedCashInDrawer)}*',
      );

    final int? actualCash = report.actualCashCounted;
    final int? variance = report.cashVariance;
    if (actualCash != null && variance != null) {
      final String varianceText = variance == 0
          ? l10n.historyClosingVarianceMatch
          : (variance > 0
              ? l10n.historyClosingVarianceOver(
                  AppFormatters.currency(variance),
                )
              : l10n.historyClosingVarianceShort(
                  AppFormatters.currency(variance.abs()),
                ));
      buffer
        ..writeln(
          '• ${l10n.historyClosingActualCashLabel}: ${AppFormatters.currency(actualCash)}',
        )
        ..writeln('• $varianceText');
    }

    if (report.debtCount > 0 || report.remainingDebt > 0) {
      buffer
        ..writeln()
        ..writeln(
          '• ${l10n.historyClosingNewDebtSales(report.debtCount)}: ${AppFormatters.currency(report.debtSalesTotal)}',
        )
        ..writeln(
          '• ${l10n.historyRemainingDebt}: ${AppFormatters.currency(report.remainingDebt)}',
        );
    }

    if (report.bestSeller != null && report.bestSeller!.trim().isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('${l10n.historyBestSeller}: ${report.bestSeller!.trim()}');
    }

    return buffer.toString().trimRight();
  }

  /// Formats a WhatsApp-ready proof-of-payment receipt for a debt repayment.
  static String buildDebtPaymentReceiptMessage({
    required AppLocalizations l10n,
    required DebtPaymentReceiptData payment,
    required StoreProfile storeProfile,
  }) {
    final String storeName = storeProfile.name.trim().isNotEmpty
        ? storeProfile.name.trim()
        : l10n.appTitle;

    final StringBuffer buffer = StringBuffer()
      ..writeln('*${l10n.debtReceiptShareHeader} — $storeName*')
      ..writeln(AppFormatters.dateTime(payment.createdAt))
      ..writeln()
      ..writeln('${l10n.historyDefaultCustomer}: *${payment.customerName}*');

    if (payment.transactionId != null) {
      buffer.writeln(
        '${l10n.receiptNumberLabel}: ${AppFormatters.transactionId(payment.transactionId!)}',
      );
    }

    buffer.writeln(
      '${l10n.debtReceiptPaidAmount}: *${AppFormatters.currency(payment.amount)}*',
    );

    if (payment.remainingDebt != null) {
      if (payment.isPaidOff) {
        buffer.writeln('${l10n.debtReceiptRemaining}: *${l10n.debtReceiptPaidOff}*');
      } else {
        buffer.writeln(
          '${l10n.debtReceiptRemaining}: ${AppFormatters.currency(payment.remainingDebt!)}',
        );
      }
    }

    if (payment.note.trim().isNotEmpty) {
      buffer.writeln('${l10n.historyPaymentNoteLabel}: ${payment.note.trim()}');
    }

    final String footer = storeProfile.receiptFooter.trim().isNotEmpty
        ? storeProfile.receiptFooter.trim()
        : l10n.receiptDefaultFooter;
    buffer
      ..writeln()
      ..write(footer);

    if (storeProfile.phone.trim().isNotEmpty) {
      buffer.write('\n$storeName (${storeProfile.phone.trim()})');
    }

    return buffer.toString().trimRight();
  }
}
