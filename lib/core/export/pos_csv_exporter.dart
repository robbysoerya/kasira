import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../features/cashier/domain/entities/cart_item.dart';
import '../../features/debts/domain/entities/customer.dart';
import '../../features/printer/domain/entities/printer_device.dart';
import '../../features/products/domain/entities/product.dart';
import '../formatting/formatters.dart';

typedef CsvShareCallback = Future<void> Function({
  required String csvContent,
  required String fileName,
  required String subject,
  Rect? sharePositionOrigin,
});

/// RFC-4180 CSV builder (UTF-8 with BOM for Microsoft Excel compatibility and
/// spreadsheet formula-injection neutralization) + OS share helper.
abstract final class PosCsvExporter {
  static const String _utf8Bom = '\uFEFF';

  /// Escapes a text cell per RFC-4180 and neutralizes leading formula
  /// characters (`=`, `+`, `@`, `\t`, `\r`) so exported spreadsheets open safely.
  static String escapeTextCell(String raw) {
    String safe = raw;
    if (safe.isNotEmpty) {
      final String first = safe[0];
      if (first == '=' ||
          first == '+' ||
          first == '@' ||
          first == '\t' ||
          first == '\r') {
        safe = "'$safe";
      }
    }
    if (safe.contains(',') ||
        safe.contains('"') ||
        safe.contains('\n') ||
        safe.contains('\r')) {
      return '"${safe.replaceAll('"', '""')}"';
    }
    return safe;
  }

  /// Formats a numeric cell cleanly without altering signs or digits.
  static String formatIntCell(int value) => value.toString();

  static String _row(List<String> cells) => cells.join(',');

  /// Zero-allocation, isolate-safe `HH:mm` formatter (avoids `intl` locale
  /// table lookups inside background isolates).
  static String _localTimeHm(DateTime dateTime) {
    final DateTime local = dateTime.toLocal();
    final String hh = local.hour.toString().padLeft(2, '0');
    final String mm = local.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  static const int _isolateRowThreshold = 200;

  /// Offloads [buildSalesCsv] to a background isolate when the row count is
  /// large (`>= 200`) so heavy exports never stall UI animations while small
  /// exports avoid isolate spawn overhead.
  static Future<String> buildSalesCsvInIsolate({
    required List<TransactionRecord> transactions,
    required Map<int, List<ReceiptLineItem>> itemsByTransaction,
    required Map<int, String> customerByTransaction,
    required List<DebtPaymentRecord> debtPayments,
  }) async {
    if (transactions.length + debtPayments.length < _isolateRowThreshold) {
      return buildSalesCsv(
        transactions: transactions,
        itemsByTransaction: itemsByTransaction,
        customerByTransaction: customerByTransaction,
        debtPayments: debtPayments,
      );
    }
    return Isolate.run(
      () => buildSalesCsv(
        transactions: transactions,
        itemsByTransaction: itemsByTransaction,
        customerByTransaction: customerByTransaction,
        debtPayments: debtPayments,
      ),
    );
  }

  /// Builds a period sales & debt-repayment CSV report ordered newest-first.
  static String buildSalesCsv({
    required List<TransactionRecord> transactions,
    required Map<int, List<ReceiptLineItem>> itemsByTransaction,
    required Map<int, String> customerByTransaction,
    required List<DebtPaymentRecord> debtPayments,
  }) {
    final List<({DateTime sortAt, List<String> cells})> rows =
        <({DateTime sortAt, List<String> cells})>[];

    for (final TransactionRecord txn in transactions) {
      final List<ReceiptLineItem> items =
          itemsByTransaction[txn.id] ?? const <ReceiptLineItem>[];
      final String itemSummary = items
          .map((ReceiptLineItem i) => '${i.name} x${i.qty}')
          .join('; ');
      final String methodLabel = switch (txn.paymentType) {
        PaymentMethodType.cash => 'Tunai',
        PaymentMethodType.qris => 'QRIS',
        PaymentMethodType.debt => 'Hutang',
      };
      final String customer =
          customerByTransaction[txn.id] ?? txn.customerName ?? '';

      rows.add((
        sortAt: txn.createdAt,
        cells: <String>[
          escapeTextCell(AppFormatters.localIsoDate(txn.createdAt)),
          escapeTextCell(_localTimeHm(txn.createdAt)),
          escapeTextCell('Transaksi'),
          escapeTextCell(AppFormatters.transactionId(txn.id)),
          escapeTextCell(methodLabel),
          escapeTextCell(customer),
          escapeTextCell(itemSummary),
          formatIntCell(txn.total),
          formatIntCell(txn.payment),
          formatIntCell(txn.change),
        ],
      ));
    }

    for (final DebtPaymentRecord pay in debtPayments) {
      rows.add((
        sortAt: pay.createdAt,
        cells: <String>[
          escapeTextCell(AppFormatters.localIsoDate(pay.createdAt)),
          escapeTextCell(_localTimeHm(pay.createdAt)),
          escapeTextCell('Pelunasan Piutang'),
          escapeTextCell(''),
          escapeTextCell('Pelunasan'),
          escapeTextCell(pay.customerName ?? ''),
          escapeTextCell(pay.note),
          formatIntCell(pay.amount),
          formatIntCell(pay.amount),
          formatIntCell(0),
        ],
      ));
    }

    rows.sort((a, b) => b.sortAt.compareTo(a.sortAt));

    final StringBuffer buffer = StringBuffer(_utf8Bom)
      ..writeln(
        _row(const <String>[
          'Tanggal',
          'Jam',
          'Jenis',
          'No Struk',
          'Metode',
          'Pelanggan',
          'Rincian',
          'Total (Rp)',
          'Dibayar (Rp)',
          'Kembalian (Rp)',
        ]),
      );

    for (final ({DateTime sortAt, List<String> cells}) entry in rows) {
      buffer.writeln(_row(entry.cells));
    }

    return buffer.toString();
  }

  /// Offloads [buildInventoryCsv] to a background isolate for large catalogs.
  static Future<String> buildInventoryCsvInIsolate({
    required List<Product> products,
    required Map<int, String> categoryNames,
  }) async {
    if (products.length < _isolateRowThreshold) {
      return buildInventoryCsv(
        products: products,
        categoryNames: categoryNames,
      );
    }
    return Isolate.run(
      () => buildInventoryCsv(
        products: products,
        categoryNames: categoryNames,
      ),
    );
  }

  /// Builds a product catalog & inventory health CSV report.
  static String buildInventoryCsv({
    required List<Product> products,
    required Map<int, String> categoryNames,
  }) {
    final StringBuffer buffer = StringBuffer(_utf8Bom)
      ..writeln(
        _row(const <String>[
          'ID',
          'Nama Produk',
          'Kategori',
          'Barcode',
          'Harga Jual (Rp)',
          'Harga Grosir (Rp)',
          'Lacak Stok',
          'Stok',
          'Batas Stok Rendah',
          'Status Stok',
        ]),
      );

    for (final Product product in products) {
      final String category = product.categoryId == null
          ? ''
          : (categoryNames[product.categoryId!] ?? '');
      final String status = !product.trackStock
          ? 'Tanpa Stok'
          : (product.isOutOfStock
              ? 'Habis'
              : (product.isLowStock ? 'Stok Menipis' : 'Aman'));

      buffer.writeln(
        _row(<String>[
          formatIntCell(product.id),
          escapeTextCell(product.name),
          escapeTextCell(category),
          escapeTextCell(product.barcode ?? ''),
          formatIntCell(product.price),
          formatIntCell(product.wholesalePrice),
          escapeTextCell(product.trackStock ? 'Ya' : 'Tidak'),
          formatIntCell(product.trackStock ? product.stock : 0),
          formatIntCell(product.trackStock ? product.lowStockThreshold : 0),
          escapeTextCell(status),
        ]),
      );
    }

    return buffer.toString();
  }

  /// Writes [csvContent] to a temporary `.csv` file and opens the OS share sheet.
  static Future<void> shareCsvFile({
    required String csvContent,
    required String fileName,
    required String subject,
    Rect? sharePositionOrigin,
  }) async {
    final Directory tempDir = await getTemporaryDirectory();
    final File file = File(p.join(tempDir.path, fileName));
    await file.writeAsBytes(utf8.encode(csvContent), flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(file.path, mimeType: 'text/csv')],
        subject: subject,
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
  }
}
