import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pos_app_mobile/core/database/app_database.dart';
import 'package:pos_app_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:pos_app_mobile/features/backup/data/datasources/cloud_backup_datasource.dart';
import 'package:pos_app_mobile/features/backup/data/mappers/backup_interop_mapper.dart';
import 'package:pos_app_mobile/features/backup/data/repositories/backup_repository_impl.dart';
import 'package:pos_app_mobile/features/debts/domain/entities/customer.dart';
import 'package:pos_app_mobile/features/settings/data/repositories/settings_repository_impl.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockCloudBackupDataSource extends Mock
    implements CloudBackupDataSource {}

void main() {
  test('imports Web POS v1 .json.gz mapping resellerPrice and lunas status',
      () async {
    final AppDatabase db = AppDatabase.inMemory();
    addTearDown(db.close);

    final BackupRepositoryImpl repo = BackupRepositoryImpl(
      db: db,
      authRepository: _MockAuthRepository(),
      settingsRepository: SettingsRepositoryImpl(db),
      cloudDataSource: _MockCloudBackupDataSource(),
    );

    final Map<String, dynamic> webV1Payload = <String, dynamic>{
      'version': 1,
      'exportedAt': '2026-10-01T10:00:00.000Z',
      'storeName': 'Toko Sumber Makmur',
      'data': <String, dynamic>{
        'categories': <Map<String, dynamic>>[
          <String, dynamic>{'id': 1, 'name': 'sembako'},
        ],
        'products': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 10,
            'name': 'Minyak Goreng 1L',
            'categoryId': 1,
            'price': 18000,
            'resellerPrice': 16500,
            'stock': 25,
            'low_stock_threshold': 5,
            'barcode': '8991234567890',
            'trackStock': true,
          },
        ],
        'transactions': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 1,
            'createdAt': '2026-10-01T09:00:00.000Z',
            'total': 36000,
            'payment': 36000,
            'change': 0,
            'itemCount': 1,
            'paymentType': 'debt',
          },
        ],
        'transaction_items': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 1,
            'transactionId': 1,
            'productId': 10,
            'name': 'Minyak Goreng 1L',
            'price': 18000,
            'qty': 2,
          },
        ],
        'stock_movements': <Map<String, dynamic>>[],
        'settings': <Map<String, dynamic>>[
          <String, dynamic>{'key': 'storeName', 'value': 'Toko Sumber Makmur'},
        ],
        'customers': <Map<String, dynamic>>[
          <String, dynamic>{'id': 1, 'name': 'Bu Sari', 'phone': '08111'},
        ],
        'debts': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 1,
            'customerId': 1,
            'transactionId': 1,
            'amount': 36000,
            'paidAmount': 36000,
            'status': 'lunas',
            'createdAt': '2026-10-01T09:00:00.000Z',
          },
        ],
        'debt_payments': <Map<String, dynamic>>[],
      },
    };

    final Uint8List gzBytes =
        Uint8List.fromList(gzip.encode(utf8.encode(jsonEncode(webV1Payload))));

    final result = await repo.restoreFromLocalBytes(
      bytes: gzBytes,
      fileName: 'pos-backup-2026-10-01.json.gz',
    );
    expect(result.isSuccess, isTrue);

    final List<ProductRow> products = await db.select(db.products).get();
    expect(products.length, 1);
    expect(products.first.wholesalePrice, 16500);
    expect(products.first.lowStockThreshold, 5);

    final List<DebtRow> debts = await db.select(db.debts).get();
    expect(debts.length, 1);
    expect(DebtStatus.fromDbString(debts.first.status), DebtStatus.paid);

    // Export back to Web v1 format and verify 'lunas' & 'resellerPrice' round-trip
    final Map<String, dynamic> exported =
        BackupInteropMapper.buildWebV1Envelope(
      storeName: 'Toko Sumber Makmur',
      categories: await db.select(db.categories).get(),
      products: products,
      transactions: await db.select(db.transactions).get(),
      transactionItems: await db.select(db.transactionItems).get(),
      stockMovements: await db.select(db.stockMovements).get(),
      settings: await db.select(db.settings).get(),
      customers: await db.select(db.customers).get(),
      debts: debts,
      debtPayments: await db.select(db.debtPayments).get(),
    );

    final Map<String, dynamic> exportedData =
        exported['data'] as Map<String, dynamic>;
    final List<dynamic> exportedProducts =
        exportedData['products'] as List<dynamic>;
    final List<dynamic> exportedDebts = exportedData['debts'] as List<dynamic>;
    expect(
      (exportedProducts.first as Map<String, dynamic>)['resellerPrice'],
      16500,
    );
    expect(
      (exportedDebts.first as Map<String, dynamic>)['status'],
      'lunas',
    );
  });

  test('chunked batch restore imports >600 products accurately across chunks',
      () async {
    final AppDatabase db = AppDatabase.inMemory();
    addTearDown(db.close);

    final BackupRepositoryImpl repo = BackupRepositoryImpl(
      db: db,
      authRepository: _MockAuthRepository(),
      settingsRepository: SettingsRepositoryImpl(db),
      cloudDataSource: _MockCloudBackupDataSource(),
    );

    const int totalProducts = 620; // > 500 chunk size
    final Map<String, dynamic> payload = <String, dynamic>{
      'version': 1,
      'exportedAt': '2026-12-21T10:00:00.000Z',
      'storeName': 'Toko Besar',
      'data': <String, dynamic>{
        'categories': <Map<String, dynamic>>[
          <String, dynamic>{'id': 1, 'name': 'sembako'},
        ],
        'products': List<Map<String, dynamic>>.generate(
          totalProducts,
          (int i) => <String, dynamic>{
            'id': i + 1,
            'name': 'Produk #$i',
            'categoryId': 1,
            'price': 5000 + i,
            'resellerPrice': 4500 + i,
            'stock': 10 + (i % 50),
            'low_stock_threshold': 5,
            'trackStock': true,
          },
        ),
        'transactions': const <Map<String, dynamic>>[],
        'transaction_items': const <Map<String, dynamic>>[],
        'stock_movements': const <Map<String, dynamic>>[],
        'settings': const <Map<String, dynamic>>[],
        'customers': const <Map<String, dynamic>>[],
        'debts': const <Map<String, dynamic>>[],
        'debt_payments': const <Map<String, dynamic>>[],
      },
    };

    final Uint8List gzBytes =
        Uint8List.fromList(gzip.encode(utf8.encode(jsonEncode(payload))));
    final result = await repo.restoreFromLocalBytes(
      bytes: gzBytes,
      fileName: 'pos-backup-large.json.gz',
    );
    expect(result.isSuccess, isTrue);

    final List<ProductRow> restored = await db.select(db.products).get();
    expect(restored, hasLength(totalProducts));
    expect(restored.last.name, 'Produk #619');
    expect(restored.last.wholesalePrice, 4500 + 619);
  });
}
