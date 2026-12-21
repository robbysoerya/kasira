import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../auth/domain/repositories/auth_repository.dart';
import '../../../debts/domain/entities/customer.dart';
import '../../../settings/domain/repositories/settings_repository.dart';
import '../../domain/entities/cloud_backup_item.dart';
import '../../domain/repositories/backup_repository.dart';
import '../datasources/cloud_backup_datasource.dart';
import '../mappers/backup_interop_mapper.dart';

class BackupRepositoryImpl implements BackupRepository {
  BackupRepositoryImpl({
    required this._db,
    required this._authRepository,
    required this._settingsRepository,
    required this._cloudDataSource,
  });

  final AppDatabase _db;
  final AuthRepository _authRepository;
  final SettingsRepository _settingsRepository;
  final CloudBackupDataSource _cloudDataSource;

  static const int _batchChunkSize = 500;

  Future<void> _insertInChunks<T extends Table, D>(
    TableInfo<T, D> table,
    List<Insertable<D>> rows, {
    InsertMode mode = InsertMode.insert,
  }) async {
    if (rows.isEmpty) return;
    for (int offset = 0; offset < rows.length; offset += _batchChunkSize) {
      if (offset > 0) {
        await Future<void>.delayed(Duration.zero);
      }
      final int end = (offset + _batchChunkSize < rows.length)
          ? offset + _batchChunkSize
          : rows.length;
      final List<Insertable<D>> chunk = rows.sublist(offset, end);
      await _db.batch((Batch b) {
        b.insertAll(table, chunk, mode: mode);
      });
    }
  }

  Future<(Uint8List, String)> _buildCompressedSnapshot(String storeName) async {
    final (
      List<CategoryRow> categories,
      List<ProductRow> products,
      List<TransactionRow> transactions,
      List<TransactionItemRow> transactionItems,
      List<StockMovementRow> stockMovements,
      List<SettingRow> settings,
      List<CustomerRow> customers,
      List<DebtRow> debts,
      List<DebtPaymentRow> debtPayments,
    ) = await (
      _db.select(_db.categories).get(),
      _db.select(_db.products).get(),
      _db.select(_db.transactions).get(),
      _db.select(_db.transactionItems).get(),
      _db.select(_db.stockMovements).get(),
      _db.select(_db.settings).get(),
      _db.select(_db.customers).get(),
      _db.select(_db.debts).get(),
      _db.select(_db.debtPayments).get(),
    ).wait;

    final Uint8List gzipBytes =
        await BackupInteropMapper.buildAndEncodeGzipInIsolate(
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
    final String dateTag = AppFormatters.localIsoDate(DateTime.now());
    return (gzipBytes, 'pos-backup-$dateTag.json.gz');
  }

  Future<void> _restoreEnvelopeAtomically(Map<String, dynamic> envelope) async {
    final Map<String, dynamic> data =
        envelope['data'] as Map<String, dynamic>;

    final List<CategoriesCompanion> categoryCompanions = <CategoriesCompanion>[
      for (final Map<String, dynamic> row
          in ((data['categories'] as List<dynamic>?) ?? <dynamic>[])
              .whereType<Map<String, dynamic>>())
        CategoriesCompanion(
          id: row['id'] != null
              ? Value<int>((row['id'] as num).toInt())
              : const Value<int>.absent(),
          name: Value<String>('${row['name'] ?? ''}'.trim().toLowerCase()),
        ),
    ];

    final List<ProductsCompanion> productCompanions = <ProductsCompanion>[
      for (final Map<String, dynamic> row
          in ((data['products'] as List<dynamic>?) ?? <dynamic>[])
              .whereType<Map<String, dynamic>>())
        () {
          final int price = (row['price'] as num?)?.toInt() ?? 0;
          final int wholesale = (row['resellerPrice'] as num?)?.toInt() ??
              (row['wholesalePrice'] as num?)?.toInt() ??
              price;
          return ProductsCompanion(
            id: row['id'] != null
                ? Value<int>((row['id'] as num).toInt())
                : const Value<int>.absent(),
            name: Value<String>('${row['name'] ?? ''}'),
            categoryId: Value<int?>((row['categoryId'] as num?)?.toInt()),
            price: Value<int>(price),
            wholesalePrice: Value<int>(wholesale),
            stock: Value<int>((row['stock'] as num?)?.toInt() ?? 0),
            lowStockThreshold: Value<int>(
              (row['low_stock_threshold'] as num?)?.toInt() ?? 0,
            ),
            barcode: Value<String?>(row['barcode'] as String?),
            trackStock: Value<bool>((row['trackStock'] as bool?) ?? false),
          );
        }(),
    ];

    final List<TransactionsCompanion> txnCompanions = <TransactionsCompanion>[
      for (final Map<String, dynamic> row
          in ((data['transactions'] as List<dynamic>?) ?? <dynamic>[])
              .whereType<Map<String, dynamic>>())
        TransactionsCompanion(
          id: row['id'] != null
              ? Value<int>((row['id'] as num).toInt())
              : const Value<int>.absent(),
          createdAt: Value<String>('${row['createdAt'] ?? ''}'),
          total: Value<int>((row['total'] as num?)?.toInt() ?? 0),
          payment: Value<int>((row['payment'] as num?)?.toInt() ?? 0),
          change: Value<int>((row['change'] as num?)?.toInt() ?? 0),
          itemCount: Value<int>((row['itemCount'] as num?)?.toInt() ?? 0),
          paymentType: Value<String>('${row['paymentType'] ?? 'cash'}'),
        ),
    ];

    final List<TransactionItemsCompanion> txnItemCompanions =
        <TransactionItemsCompanion>[
      for (final Map<String, dynamic> row
          in ((data['transaction_items'] as List<dynamic>?) ?? <dynamic>[])
              .whereType<Map<String, dynamic>>())
        TransactionItemsCompanion(
          id: row['id'] != null
              ? Value<int>((row['id'] as num).toInt())
              : const Value<int>.absent(),
          transactionId:
              Value<int>((row['transactionId'] as num?)?.toInt() ?? 0),
          productId: Value<String>('${row['productId'] ?? ''}'),
          name: Value<String>('${row['name'] ?? ''}'),
          price: Value<int>((row['price'] as num?)?.toInt() ?? 0),
          qty: Value<int>((row['qty'] as num?)?.toInt() ?? 1),
        ),
    ];

    final List<StockMovementsCompanion> movementCompanions =
        <StockMovementsCompanion>[
      for (final Map<String, dynamic> row
          in ((data['stock_movements'] as List<dynamic>?) ?? <dynamic>[])
              .whereType<Map<String, dynamic>>())
        StockMovementsCompanion(
          id: row['id'] != null
              ? Value<int>((row['id'] as num).toInt())
              : const Value<int>.absent(),
          productId: Value<int>((row['productId'] as num?)?.toInt() ?? 0),
          delta: Value<int>((row['delta'] as num?)?.toInt() ?? 0),
          reason: Value<String>('${row['reason'] ?? 'manual'}'),
          createdAt: Value<String>('${row['createdAt'] ?? ''}'),
          transactionId: Value<int?>((row['transactionId'] as num?)?.toInt()),
        ),
    ];

    final List<SettingsCompanion> settingCompanions = <SettingsCompanion>[
      for (final Map<String, dynamic> row
          in ((data['settings'] as List<dynamic>?) ?? <dynamic>[])
              .whereType<Map<String, dynamic>>())
        if ('${row['key'] ?? ''}'.isNotEmpty)
          SettingsCompanion.insert(
            key: '${row['key']}',
            value: jsonEncode(row['value']),
          ),
    ];

    final List<CustomersCompanion> customerCompanions = <CustomersCompanion>[
      for (final Map<String, dynamic> row
          in ((data['customers'] as List<dynamic>?) ?? <dynamic>[])
              .whereType<Map<String, dynamic>>())
        CustomersCompanion(
          id: row['id'] != null
              ? Value<int>((row['id'] as num).toInt())
              : const Value<int>.absent(),
          name: Value<String>('${row['name'] ?? ''}'),
          phone: Value<String>('${row['phone'] ?? ''}'),
        ),
    ];

    final List<DebtsCompanion> debtCompanions = <DebtsCompanion>[
      for (final Map<String, dynamic> row
          in ((data['debts'] as List<dynamic>?) ?? <dynamic>[])
              .whereType<Map<String, dynamic>>())
        DebtsCompanion(
          id: row['id'] != null
              ? Value<int>((row['id'] as num).toInt())
              : const Value<int>.absent(),
          customerId: Value<int>((row['customerId'] as num?)?.toInt() ?? 0),
          transactionId:
              Value<int>((row['transactionId'] as num?)?.toInt() ?? 0),
          amount: Value<int>((row['amount'] as num?)?.toInt() ?? 0),
          paidAmount: Value<int>((row['paidAmount'] as num?)?.toInt() ?? 0),
          status: Value<String>(
            DebtStatus.fromDbString('${row['status'] ?? 'pending'}').name,
          ),
          createdAt: Value<String>('${row['createdAt'] ?? ''}'),
        ),
    ];

    final List<DebtPaymentsCompanion> debtPaymentCompanions =
        <DebtPaymentsCompanion>[
      for (final Map<String, dynamic> row
          in ((data['debt_payments'] as List<dynamic>?) ?? <dynamic>[])
              .whereType<Map<String, dynamic>>())
        DebtPaymentsCompanion(
          id: row['id'] != null
              ? Value<int>((row['id'] as num).toInt())
              : const Value<int>.absent(),
          debtId: Value<int>((row['debtId'] as num?)?.toInt() ?? 0),
          amount: Value<int>((row['amount'] as num?)?.toInt() ?? 0),
          note: Value<String>('${row['note'] ?? ''}'),
          createdAt: Value<String>('${row['createdAt'] ?? ''}'),
        ),
    ];

    await _db.transaction(() async {
      await _db.delete(_db.debtPayments).go();
      await _db.delete(_db.debts).go();
      await _db.delete(_db.customers).go();
      await _db.delete(_db.stockMovements).go();
      await _db.delete(_db.transactionItems).go();
      await _db.delete(_db.transactions).go();
      await _db.delete(_db.products).go();
      await _db.delete(_db.categories).go();
      await _db.delete(_db.settings).go();

      await _insertInChunks(_db.categories, categoryCompanions);
      await _insertInChunks(_db.products, productCompanions);
      await _insertInChunks(_db.transactions, txnCompanions);
      await _insertInChunks(_db.transactionItems, txnItemCompanions);
      await _insertInChunks(_db.stockMovements, movementCompanions);
      await _insertInChunks(
        _db.settings,
        settingCompanions,
        mode: InsertMode.insertOrReplace,
      );
      await _insertInChunks(_db.customers, customerCompanions);
      await _insertInChunks(_db.debts, debtCompanions);
      await _insertInChunks(_db.debtPayments, debtPaymentCompanions);
    });
  }

  @override
  Future<Result<String>> exportLocalBackupFile(String storeName) async {
    try {
      final (Uint8List bytes, String filename) =
          await _buildCompressedSnapshot(storeName);
      final Directory tempDir = await getTemporaryDirectory();
      final File file = File(p.join(tempDir.path, filename));
      await file.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[XFile(file.path)],
          subject: filename,
        ),
      );
      await _settingsRepository.saveLastBackupTime(DateTime.now());
      return Success<String>(file.path);
    } on Object catch (error) {
      return ErrorResult<String>(BackupFailure(error.toString()));
    }
  }

  @override
  Future<Result<void>> restoreFromLocalBytes({
    required Uint8List bytes,
    required String fileName,
  }) async {
    try {
      final Map<String, dynamic> envelope =
          await BackupInteropMapper.decodeBackupInIsolate(
        bytes: bytes,
        isGzipped: fileName.toLowerCase().endsWith('.gz'),
      );
      await _restoreEnvelopeAtomically(envelope);
      return const Success<void>(null);
    } on Object catch (error) {
      return ErrorResult<void>(BackupFailure(error.toString()));
    }
  }

  @override
  Future<Result<CloudBackupItem>> uploadCloudBackup(String storeName) async {
    final Result<String> tokenResult =
        await _authRepository.getCloudDriveAccessToken();
    if (tokenResult is ErrorResult<String>) {
      return ErrorResult<CloudBackupItem>(tokenResult.failure);
    }
    final String token = (tokenResult as Success<String>).data;

    try {
      final (Uint8List bytes, String filename) =
          await _buildCompressedSnapshot(storeName);
      final CloudBackupItem uploaded = await _cloudDataSource.uploadBackup(
        accessToken: token,
        fileName: filename,
        bytes: bytes,
      );
      await _settingsRepository.saveLastBackupTime(DateTime.now());
      return Success<CloudBackupItem>(uploaded);
    } on Object catch (error) {
      return ErrorResult<CloudBackupItem>(BackupFailure(error.toString()));
    }
  }

  @override
  Future<Result<List<CloudBackupItem>>> listCloudBackups() async {
    final Result<String> tokenResult =
        await _authRepository.getCloudDriveAccessToken();
    if (tokenResult is ErrorResult<String>) {
      return ErrorResult<List<CloudBackupItem>>(tokenResult.failure);
    }
    final String token = (tokenResult as Success<String>).data;

    try {
      final List<CloudBackupItem> items =
          await _cloudDataSource.listBackups(accessToken: token);
      return Success<List<CloudBackupItem>>(items);
    } on Object catch (error) {
      return ErrorResult<List<CloudBackupItem>>(BackupFailure(error.toString()));
    }
  }

  @override
  Future<Result<void>> restoreFromCloudBackup(String fileId) async {
    final Result<String> tokenResult =
        await _authRepository.getCloudDriveAccessToken();
    if (tokenResult is ErrorResult<String>) {
      return ErrorResult<void>(tokenResult.failure);
    }
    final String token = (tokenResult as Success<String>).data;

    try {
      final Uint8List bytes = await _cloudDataSource.downloadBackup(
        accessToken: token,
        fileId: fileId,
      );
      final Map<String, dynamic> envelope =
          await BackupInteropMapper.decodeBackupInIsolate(
        bytes: bytes,
        isGzipped: true,
      );
      await _restoreEnvelopeAtomically(envelope);
      return const Success<void>(null);
    } on Object catch (error) {
      return ErrorResult<void>(BackupFailure(error.toString()));
    }
  }
}
