import 'package:easy_thermal_printer/easy_thermal_printer.dart';

import '../../../../core/formatting/formatters.dart';
import '../../domain/entities/printer_device.dart';

abstract final class ReceiptBuilderMapper {
  static PaperSize toPaperSize(PrinterPaperWidth width) {
    return switch (width) {
      PrinterPaperWidth.mm58 => PaperSize.mm58,
      PrinterPaperWidth.mm80 => PaperSize.mm80,
    };
  }

  static ReceiptSectionText buildTransactionReceipt({
    required ReceiptData receipt,
    required StoreProfile store,
    required PrinterPaperWidth paperWidth,
  }) {
    final int charsPerLine = toPaperSize(paperWidth).charactersPerLine;
    final String doubleLine = '=' * charsPerLine;
    final ReceiptSectionText builder = ReceiptSectionText();

    // Header
    builder.addText(
      store.name.trim().isEmpty ? 'My Store' : store.name.trim(),
      alignment: ReceiptAlignment.center,
      style: ReceiptTextStyleType.bold,
      size: ReceiptTextSizeType.large,
    );

    if (store.address.trim().isNotEmpty) {
      for (final String line in store.address.split('\n')) {
        final String trimmed = line.trim();
        if (trimmed.isNotEmpty) {
          builder.addText(
            trimmed,
            alignment: ReceiptAlignment.center,
            size: ReceiptTextSizeType.small,
          );
        }
      }
    }

    if (store.phone.trim().isNotEmpty) {
      final String phone = store.phone.trim();
      final bool hasPrefix =
          RegExp(r'^(telp|tel|phone|no|wa|whatsapp)', caseSensitive: false)
              .hasMatch(phone);
      builder.addText(
        hasPrefix ? phone : 'Telp: $phone',
        alignment: ReceiptAlignment.center,
        size: ReceiptTextSizeType.small,
      );
    }

    builder
      ..addText(doubleLine, alignment: ReceiptAlignment.center)
      ..addText(
        'Tanggal : ${AppFormatters.receiptDate(receipt.createdAt)}',
        alignment: ReceiptAlignment.left,
      )
      ..addText(
        'Jam     : ${AppFormatters.receiptTime(receipt.createdAt)}',
        alignment: ReceiptAlignment.left,
      )
      ..addText(
        'No      : ${AppFormatters.transactionId(receipt.transactionId)}',
        alignment: ReceiptAlignment.left,
      );

    if (receipt.paymentType == PaymentMethodType.qris) {
      builder.addText(
        'Metode  : QRIS',
        alignment: ReceiptAlignment.left,
        style: ReceiptTextStyleType.bold,
      );
    } else if (receipt.paymentType == PaymentMethodType.debt) {
      builder.addText(
        'HUTANG  : ${receipt.customerName ?? 'Pelanggan'}',
        alignment: ReceiptAlignment.left,
        style: ReceiptTextStyleType.bold,
      );
    }

    builder.addSpacer(useDashed: true);

    // Items
    for (final ReceiptLineItem item in receipt.items) {
      final String name = item.name.length > charsPerLine
          ? '${item.name.substring(0, charsPerLine - 1)}...'
          : item.name;
      builder
        ..addText(name, alignment: ReceiptAlignment.left)
        ..addLeftRightText(
          '  ${item.qty}x ${AppFormatters.receiptCurrency(item.price)}',
          AppFormatters.receiptCurrency(item.subtotal),
        );
    }

    builder
      ..addSpacer(useDashed: true)
      ..addLeftRightText(
        'TOTAL',
        AppFormatters.receiptCurrency(receipt.total),
        leftStyle: ReceiptTextStyleType.bold,
        rightStyle: ReceiptTextStyleType.bold,
      );

    switch (receipt.paymentType) {
      case PaymentMethodType.cash:
        builder
          ..addLeftRightText(
            'Bayar',
            AppFormatters.receiptCurrency(receipt.payment),
          )
          ..addLeftRightText(
            'Kembali',
            AppFormatters.receiptCurrency(receipt.change),
          );
      case PaymentMethodType.qris:
        builder.addLeftRightText(
          'QRIS (LUNAS)',
          AppFormatters.receiptCurrency(receipt.total),
        );
      case PaymentMethodType.debt:
        if (receipt.payment > 0) {
          builder.addLeftRightText(
            'DP',
            AppFormatters.receiptCurrency(receipt.payment),
          );
        }
        builder.addLeftRightText(
          'Sisa Hutang',
          AppFormatters.receiptCurrency(receipt.remainingDebt),
          rightStyle: ReceiptTextStyleType.bold,
        );
    }

    builder.addText(doubleLine, alignment: ReceiptAlignment.center);

    final String footer = store.receiptFooter.trim().isEmpty
        ? 'Terima kasih!'
        : store.receiptFooter.trim();
    for (final String line in footer.split('\n')) {
      builder.addText(line.trim(), alignment: ReceiptAlignment.center);
    }

    builder
      ..addSpacer(count: 2)
      ..addCut();

    return builder;
  }

  static ReceiptSectionText buildTestReceipt({
    required StoreProfile store,
    required PrinterPaperWidth paperWidth,
  }) {
    return ReceiptSectionText()
      ..addText(
        store.name.trim().isEmpty ? 'Kasira' : store.name.trim(),
        alignment: ReceiptAlignment.center,
        style: ReceiptTextStyleType.bold,
        size: ReceiptTextSizeType.large,
      )
      ..addSpacer(useDashed: true)
      ..addText(
        'Tes Cetak Printer Bluetooth',
        alignment: ReceiptAlignment.center,
      )
      ..addText(
        'Kertas: ${paperWidth == PrinterPaperWidth.mm80 ? '80mm' : '58mm'}',
        alignment: ReceiptAlignment.center,
      )
      ..addText(
        AppFormatters.dateTime(DateTime.now()),
        alignment: ReceiptAlignment.center,
      )
      ..addSpacer(useDashed: true)
      ..addText(
        store.receiptFooter.trim().isEmpty
            ? 'Terima kasih!'
            : store.receiptFooter.trim(),
        alignment: ReceiptAlignment.center,
      )
      ..addSpacer(count: 2)
      ..addCut();
  }

  static ReceiptSectionText buildClosingReport({
    required ClosingReportData report,
    required StoreProfile store,
    required PrinterPaperWidth paperWidth,
  }) {
    final int charsPerLine = toPaperSize(paperWidth).charactersPerLine;
    final String doubleLine = '=' * charsPerLine;
    final ReceiptSectionText builder = ReceiptSectionText()
      ..addText(
        store.name.trim().isEmpty ? 'Kasira' : store.name.trim(),
        alignment: ReceiptAlignment.center,
        style: ReceiptTextStyleType.bold,
        size: ReceiptTextSizeType.large,
      )
      ..addText(
        'RINGKASAN KASIR',
        alignment: ReceiptAlignment.center,
        style: ReceiptTextStyleType.bold,
      )
      ..addText(doubleLine, alignment: ReceiptAlignment.center)
      ..addText(
        'Periode : ${report.periodLabel}',
        alignment: ReceiptAlignment.left,
      )
      ..addText(
        'Cetak   : ${AppFormatters.dateTime(report.generatedAt)}',
        alignment: ReceiptAlignment.left,
      )
      ..addText(
        'Trx     : ${report.transactionCount} transaksi',
        alignment: ReceiptAlignment.left,
      )
      ..addSpacer(useDashed: true)
      ..addLeftRightText(
        'Tunai (${report.cashCount}x)',
        AppFormatters.receiptCurrency(report.cashRevenue),
      )
      ..addLeftRightText(
        'QRIS (${report.qrisCount}x)',
        AppFormatters.receiptCurrency(report.qrisRevenue),
      )
      ..addLeftRightText(
        'DP & Pelunasan',
        AppFormatters.receiptCurrency(report.debtPaymentsCollected),
      )
      ..addSpacer(useDashed: true)
      ..addLeftRightText(
        'TOTAL PENDAPATAN',
        AppFormatters.receiptCurrency(report.totalRevenue),
        leftStyle: ReceiptTextStyleType.bold,
        rightStyle: ReceiptTextStyleType.bold,
      )
      ..addLeftRightText(
        'KAS DI LACI',
        AppFormatters.receiptCurrency(report.expectedCashInDrawer),
        leftStyle: ReceiptTextStyleType.bold,
        rightStyle: ReceiptTextStyleType.bold,
      );

    final int? actualCash = report.actualCashCounted;
    final int? variance = report.cashVariance;
    if (actualCash != null && variance != null) {
      final String varianceLabel = variance == 0
          ? 'PAS'
          : (variance > 0
              ? '+${AppFormatters.receiptCurrency(variance)}'
              : '-${AppFormatters.receiptCurrency(variance.abs())}');
      builder
        ..addLeftRightText(
          'Kas Fisik',
          AppFormatters.receiptCurrency(actualCash),
        )
        ..addLeftRightText(
          'Selisih',
          varianceLabel,
          rightStyle: ReceiptTextStyleType.bold,
        );
    }

    if (report.debtCount > 0 || report.remainingDebt > 0) {
      builder
        ..addSpacer(useDashed: true)
        ..addLeftRightText(
          'Piutang Baru (${report.debtCount}x)',
          AppFormatters.receiptCurrency(report.debtSalesTotal),
        )
        ..addLeftRightText(
          'Sisa Piutang',
          AppFormatters.receiptCurrency(report.remainingDebt),
        );
    }

    if (report.bestSeller != null && report.bestSeller!.trim().isNotEmpty) {
      builder
        ..addSpacer(useDashed: true)
        ..addText(
          'Terlaris: ${report.bestSeller!.trim()}',
          alignment: ReceiptAlignment.left,
        );
    }

    builder
      ..addText(doubleLine, alignment: ReceiptAlignment.center)
      ..addSpacer(count: 2)
      ..addCut();

    return builder;
  }

  static ReceiptSectionText buildDebtPaymentReceipt({
    required DebtPaymentReceiptData payment,
    required StoreProfile store,
    required PrinterPaperWidth paperWidth,
  }) {
    final int charsPerLine = toPaperSize(paperWidth).charactersPerLine;
    final String doubleLine = '=' * charsPerLine;
    final ReceiptSectionText builder = ReceiptSectionText()
      ..addText(
        store.name.trim().isEmpty ? 'Kasira' : store.name.trim(),
        alignment: ReceiptAlignment.center,
        style: ReceiptTextStyleType.bold,
        size: ReceiptTextSizeType.large,
      );

    if (store.address.trim().isNotEmpty) {
      for (final String line in store.address.split('\n')) {
        final String trimmed = line.trim();
        if (trimmed.isNotEmpty) {
          builder.addText(
            trimmed,
            alignment: ReceiptAlignment.center,
            size: ReceiptTextSizeType.small,
          );
        }
      }
    }

    if (store.phone.trim().isNotEmpty) {
      final String phone = store.phone.trim();
      final bool hasPrefix =
          RegExp(r'^(telp|tel|phone|no|wa|whatsapp)', caseSensitive: false)
              .hasMatch(phone);
      builder.addText(
        hasPrefix ? phone : 'Telp: $phone',
        alignment: ReceiptAlignment.center,
        size: ReceiptTextSizeType.small,
      );
    }

    builder
      ..addText(
        'BUKTI PEMBAYARAN PIUTANG',
        alignment: ReceiptAlignment.center,
        style: ReceiptTextStyleType.bold,
      )
      ..addText(doubleLine, alignment: ReceiptAlignment.center)
      ..addText(
        'Tanggal   : ${AppFormatters.receiptDate(payment.createdAt)}',
        alignment: ReceiptAlignment.left,
      )
      ..addText(
        'Jam       : ${AppFormatters.receiptTime(payment.createdAt)}',
        alignment: ReceiptAlignment.left,
      )
      ..addText(
        'Pelanggan : ${payment.customerName}',
        alignment: ReceiptAlignment.left,
        style: ReceiptTextStyleType.bold,
      );

    if (payment.transactionId != null) {
      builder.addText(
        'Ref Struk : ${AppFormatters.transactionId(payment.transactionId!)}',
        alignment: ReceiptAlignment.left,
      );
    }

    builder
      ..addSpacer(useDashed: true)
      ..addLeftRightText(
        'Dibayar',
        AppFormatters.receiptCurrency(payment.amount),
        leftStyle: ReceiptTextStyleType.bold,
        rightStyle: ReceiptTextStyleType.bold,
      );

    if (payment.remainingDebt != null) {
      if (payment.isPaidOff) {
        builder.addLeftRightText(
          'Status',
          'LUNAS',
          rightStyle: ReceiptTextStyleType.bold,
        );
      } else {
        builder.addLeftRightText(
          'Sisa Hutang',
          AppFormatters.receiptCurrency(payment.remainingDebt!),
          rightStyle: ReceiptTextStyleType.bold,
        );
      }
    }

    if (payment.note.trim().isNotEmpty) {
      builder
        ..addSpacer(useDashed: true)
        ..addText(
          'Catatan: ${payment.note.trim()}',
          alignment: ReceiptAlignment.left,
        );
    }

    builder.addText(doubleLine, alignment: ReceiptAlignment.center);

    final String footer = store.receiptFooter.trim().isEmpty
        ? 'Terima kasih!'
        : store.receiptFooter.trim();
    for (final String line in footer.split('\n')) {
      builder.addText(line.trim(), alignment: ReceiptAlignment.center);
    }

    builder
      ..addSpacer(count: 2)
      ..addCut();

    return builder;
  }
}
