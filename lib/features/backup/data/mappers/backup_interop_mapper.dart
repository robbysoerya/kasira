import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import '../../../../core/database/app_database.dart';
import '../../../debts/domain/entities/customer.dart';

/// Serializes and deserializes Web POS `.json.gz` v1 backups off the UI thread.
abstract final class BackupInteropMapper {
  static Future<Uint8List> encodeGzipInIsolate(Map<String, dynamic> envelope) {
    return Isolate.run(() => encodeGzipSync(envelope));
  }

  /// Builds the Web POS v1 envelope, JSON-encodes, and gzips it inside a
  /// single background isolate so large exports never allocate tens of
  /// thousands of map objects on the UI isolate.
  static Future<Uint8List> buildAndEncodeGzipInIsolate({
    required String storeName,
    required List<CategoryRow> categories,
    required List<ProductRow> products,
    required List<TransactionRow> transactions,
    required List<TransactionItemRow> transactionItems,
    required List<StockMovementRow> stockMovements,
    required List<SettingRow> settings,
    required List<CustomerRow> customers,
    required List<DebtRow> debts,
    required List<DebtPaymentRow> debtPayments,
  }) {
    return Isolate.run(() {
      final Map<String, dynamic> envelope = buildWebV1Envelope(
        storeName: storeName,
        categories: categories,
        products: products,
        transactions: transactions,
        transactionItems: transactionItems,
        stockMovements: stockMovements,
        settings: settings,
        customers: customers,
        debts: debts,
        debtPayments: debtPayments,
      );
      return encodeGzipSync(envelope);
    });
  }

  static Uint8List encodeGzipSync(Map<String, dynamic> envelope) {
    final List<int> utf8Bytes = utf8.encode(jsonEncode(envelope));
    return Uint8List.fromList(gzip.encode(utf8Bytes));
  }

  static Future<Map<String, dynamic>> decodeBackupInIsolate({
    required Uint8List bytes,
    required bool isGzipped,
  }) {
    return Isolate.run(
      () => decodeBackupSync(bytes: bytes, isGzipped: isGzipped),
    );
  }

  static Map<String, dynamic> decodeBackupSync({
    required Uint8List bytes,
    required bool isGzipped,
  }) {
    final bool hasGzipMagic =
        bytes.length >= 2 && bytes[0] == 0x1f && bytes[1] == 0x8b;
    final List<int> jsonBytes =
        (isGzipped || hasGzipMagic) ? gzip.decode(bytes) : bytes;
    final Object? decoded = jsonDecode(utf8.decode(jsonBytes));
    if (decoded is! Map<String, dynamic> ||
        decoded['data'] is! Map<String, dynamic>) {
      throw const FormatException('Invalid backup envelope');
    }
    return decoded;
  }

  static Map<String, dynamic> buildWebV1Envelope({
    required String storeName,
    required List<CategoryRow> categories,
    required List<ProductRow> products,
    required List<TransactionRow> transactions,
    required List<TransactionItemRow> transactionItems,
    required List<StockMovementRow> stockMovements,
    required List<SettingRow> settings,
    required List<CustomerRow> customers,
    required List<DebtRow> debts,
    required List<DebtPaymentRow> debtPayments,
  }) {
    return <String, dynamic>{
      'version': 1,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'storeName': storeName,
      'data': <String, dynamic>{
        'categories': categories
            .map(
              (CategoryRow c) => <String, dynamic>{
                'id': c.id,
                'name': c.name,
              },
            )
            .toList(growable: false),
        'products': products
            .map(
              (ProductRow p) => <String, dynamic>{
                'id': p.id,
                'name': p.name,
                'categoryId': p.categoryId,
                'price': p.price,
                'resellerPrice': p.wholesalePrice,
                'stock': p.stock,
                'low_stock_threshold': p.lowStockThreshold,
                'barcode': p.barcode,
                'trackStock': p.trackStock,
              },
            )
            .toList(growable: false),
        'transactions': transactions
            .map(
              (TransactionRow t) => <String, dynamic>{
                'id': t.id,
                'createdAt': t.createdAt,
                'total': t.total,
                'payment': t.payment,
                'change': t.change,
                'itemCount': t.itemCount,
                'paymentType': t.paymentType,
              },
            )
            .toList(growable: false),
        'transaction_items': transactionItems
            .map(
              (TransactionItemRow i) => <String, dynamic>{
                'id': i.id,
                'transactionId': i.transactionId,
                'productId': int.tryParse(i.productId) ?? i.productId,
                'name': i.name,
                'price': i.price,
                'qty': i.qty,
              },
            )
            .toList(growable: false),
        'stock_movements': stockMovements
            .map(
              (StockMovementRow s) => <String, dynamic>{
                'id': s.id,
                'productId': s.productId,
                'delta': s.delta,
                'reason': s.reason,
                'createdAt': s.createdAt,
                'transactionId': s.transactionId,
              },
            )
            .toList(growable: false),
        'settings': settings
            .map((SettingRow s) {
              Object? decodedValue;
              try {
                decodedValue = jsonDecode(s.value);
              } on Object {
                decodedValue = s.value;
              }
              return <String, dynamic>{
                'key': s.key,
                'value': decodedValue,
              };
            })
            .toList(growable: false),
        'customers': customers
            .map(
              (CustomerRow c) => <String, dynamic>{
                'id': c.id,
                'name': c.name,
                'phone': c.phone,
              },
            )
            .toList(growable: false),
        'debts': debts
            .map(
              (DebtRow d) => <String, dynamic>{
                'id': d.id,
                'customerId': d.customerId,
                'transactionId': d.transactionId,
                'amount': d.amount,
                'paidAmount': d.paidAmount,
                'status': DebtStatus.fromDbString(d.status).toWebBackupString(),
                'createdAt': d.createdAt,
              },
            )
            .toList(growable: false),
        'debt_payments': debtPayments
            .map(
              (DebtPaymentRow p) => <String, dynamic>{
                'id': p.id,
                'debtId': p.debtId,
                'amount': p.amount,
                'note': p.note,
                'createdAt': p.createdAt,
              },
            )
            .toList(growable: false),
      },
    };
  }
}
