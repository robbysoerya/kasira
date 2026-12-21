import 'package:easy_thermal_printer/easy_thermal_printer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pos_app_mobile/features/printer/data/mappers/receipt_builder_mapper.dart';
import 'package:pos_app_mobile/features/printer/domain/entities/printer_device.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  test('builds valid 58mm and 80mm receipt sections for cash checkout', () {
    final ReceiptData receipt = ReceiptData(
      transactionId: 42,
      createdAt: DateTime(2026, 12, 16, 14, 30),
      total: 35000,
      payment: 50000,
      change: 15000,
      paymentType: PaymentMethodType.cash,
      items: const <ReceiptLineItem>[
        ReceiptLineItem(
          productId: '1',
          name: 'Kopi Susu Gula Aren',
          price: 17500,
          qty: 2,
        ),
      ],
    );

    const StoreProfile store = StoreProfile(
      name: 'Warung Nusantara',
      address: 'Jl. Merdeka No. 10\nBandung',
      phone: '08123456789',
      receiptFooter: 'Terima kasih sudah berbelanja!',
    );

    final ReceiptSectionText mm58 =
        ReceiptBuilderMapper.buildTransactionReceipt(
      receipt: receipt,
      store: store,
      paperWidth: PrinterPaperWidth.mm58,
    );
    final String content58 = mm58.getContent(0, null, 32);

    expect(content58, contains('Warung Nusantara'));
    expect(content58, contains('Telp: 08123456789'));
    expect(content58, contains('#000042'));
    expect(content58, contains('Kopi Susu Gula Aren'));
    expect(content58, contains('Rp35.000'));
    expect(content58, contains('Rp15.000'));

    final ReceiptSectionText mm80 =
        ReceiptBuilderMapper.buildTransactionReceipt(
      receipt: receipt,
      store: store,
      paperWidth: PrinterPaperWidth.mm80,
    );
    expect(mm80.contentLength, mm58.contentLength);
  });

  test('builds valid 58mm and 80mm Z-report closing sections with variance',
      () {
    final ClosingReportData report = ClosingReportData(
      periodLabel: 'Hari Ini (17 Des 2026)',
      generatedAt: DateTime(2026, 12, 17, 21, 0),
      totalRevenue: 100000,
      cashRevenue: 30000,
      cashCount: 2,
      qrisRevenue: 45000,
      qrisCount: 1,
      debtPaymentsCollected: 25000,
      debtSalesTotal: 50000,
      debtCount: 1,
      remainingDebt: 25000,
      transactionCount: 4,
      bestSeller: 'Kopi Susu (5)',
      actualCashCounted: 50000,
    );
    const StoreProfile store = StoreProfile(
      name: 'Warung Nusantara',
      address: 'Bandung',
      phone: '08123456789',
      receiptFooter: 'Terima kasih!',
    );

    final ReceiptSectionText mm58 = ReceiptBuilderMapper.buildClosingReport(
      report: report,
      store: store,
      paperWidth: PrinterPaperWidth.mm58,
    );
    final String content58 = mm58.getContent(0, null, 32);

    expect(content58, contains('RINGKASAN KASIR'));
    expect(content58, contains('Tunai (2x)'));
    expect(content58, contains('QRIS (1x)'));
    expect(content58, contains('Rp55.000')); // expected cash in drawer
    expect(content58, contains('-Rp5.000')); // variance: 50k - 55k
    expect(content58, contains('Kopi Susu (5)'));

    final ReceiptSectionText mm80 = ReceiptBuilderMapper.buildClosingReport(
      report: report,
      store: store,
      paperWidth: PrinterPaperWidth.mm80,
    );
    expect(mm80.contentLength, mm58.contentLength);
  });
}
