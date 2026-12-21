import 'dart:math' as math;

import 'package:drift/drift.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../../core/pagination/paginated_result.dart';
import '../../../lan_sync/data/services/hlc_clock.dart';
import '../../../lan_sync/domain/entities/lan_sync_models.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/stock_movement.dart';
import '../../domain/repositories/product_repository.dart';

class ProductRepositoryImpl implements ProductRepository {
  ProductRepositoryImpl(this._db);

  final AppDatabase _db;

  Product _toEntity(ProductRow row) {
    return Product(
      id: row.id,
      name: row.name,
      categoryId: row.categoryId,
      price: row.price,
      wholesalePrice: row.wholesalePrice,
      stock: row.stock,
      lowStockThreshold: row.lowStockThreshold,
      barcode: row.barcode,
      trackStock: row.trackStock,
    );
  }

  StockMovementRecord _toStockMovement(StockMovementRow row) {
    final ({StockMovementKind kind, String note}) decoded =
        StockMovementReasonCodec.decode(row.reason);
    return StockMovementRecord(
      id: row.id,
      productId: row.productId,
      delta: row.delta,
      rawReason: row.reason,
      kind: decoded.kind,
      note: decoded.note,
      createdAt: DateTime.parse(row.createdAt),
      transactionId: row.transactionId,
    );
  }

  SimpleSelectStatement<$ProductsTable, ProductRow> _buildFilteredQuery({
    int? categoryId,
    String searchQuery = '',
    ProductStockFilter stockFilter = ProductStockFilter.all,
    required int limit,
    int offset = 0,
  }) {
    final String trimmed = searchQuery.trim();
    final SimpleSelectStatement<$ProductsTable, ProductRow> query =
        _db.select(_db.products);

    query.where(($ProductsTable t) {
      Expression<bool> condition = const Constant<bool>(true);
      if (categoryId != null) {
        condition = condition & t.categoryId.equals(categoryId);
      }
      if (trimmed.isNotEmpty) {
        final String pattern = '%$trimmed%';
        condition = condition &
            (t.name.like(pattern) | t.barcode.like(pattern));
      }
      switch (stockFilter) {
        case ProductStockFilter.all:
          break;
        case ProductStockFilter.lowStock:
          condition = condition &
              t.trackStock.equals(true) &
              t.stock.isSmallerOrEqual(t.lowStockThreshold);
        case ProductStockFilter.outOfStock:
          condition = condition &
              t.trackStock.equals(true) &
              t.stock.isSmallerOrEqualValue(0);
      }
      return condition;
    });

    final List<OrderingTerm Function($ProductsTable)> orderTerms =
        switch (stockFilter) {
      ProductStockFilter.lowStock => <OrderingTerm Function($ProductsTable)>[
          ($ProductsTable t) => OrderingTerm.asc(t.stock),
          ($ProductsTable t) => OrderingTerm.asc(t.name),
          ($ProductsTable t) => OrderingTerm.asc(t.id),
        ],
      ProductStockFilter.all ||
      ProductStockFilter.outOfStock =>
        <OrderingTerm Function($ProductsTable)>[
          ($ProductsTable t) => OrderingTerm.asc(t.name),
          ($ProductsTable t) => OrderingTerm.asc(t.id),
        ],
    };

    query
      ..orderBy(orderTerms)
      ..limit(limit, offset: offset);

    return query;
  }

  @override
  Stream<List<Product>> watchFiltered({
    int? categoryId,
    String searchQuery = '',
    ProductStockFilter stockFilter = ProductStockFilter.all,
    int limit = AppConstants.defaultPageSize,
  }) {
    final SimpleSelectStatement<$ProductsTable, ProductRow> query =
        _buildFilteredQuery(
      categoryId: categoryId,
      searchQuery: searchQuery,
      stockFilter: stockFilter,
      limit: limit,
    );

    return query.watch().map(
          (List<ProductRow> rows) =>
              rows.map(_toEntity).toList(growable: false),
        );
  }

  @override
  Future<PaginatedResult<Product>> getFilteredPage({
    int? categoryId,
    String searchQuery = '',
    ProductStockFilter stockFilter = ProductStockFilter.all,
    int limit = AppConstants.defaultPageSize,
    int offset = 0,
  }) async {
    final List<ProductRow> rows = await _buildFilteredQuery(
      categoryId: categoryId,
      searchQuery: searchQuery,
      stockFilter: stockFilter,
      limit: limit + 1,
      offset: offset,
    ).get();

    final bool hasMore = rows.length > limit;
    final List<Product> items = rows
        .take(limit)
        .map(_toEntity)
        .toList(growable: false);
    return PaginatedResult<Product>(items: items, hasMore: hasMore);
  }

  @override
  Future<StockHealthSummary> getStockHealthSummary() async {
    final QueryRow row = await _db.customSelect(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN track_stock = 1 AND stock <= low_stock_threshold THEN 1 ELSE 0 END), 0) AS low_count,
        COALESCE(SUM(CASE WHEN track_stock = 1 AND stock <= 0 THEN 1 ELSE 0 END), 0) AS out_count
      FROM products
      ''',
    ).getSingle();
    return StockHealthSummary(
      lowStockCount: row.read<int>('low_count'),
      outOfStockCount: row.read<int>('out_count'),
    );
  }

  @override
  Stream<int> watchLowStockCount() {
    return _db
        .customSelect(
          '''
          SELECT COUNT(*) AS low_count
          FROM products
          WHERE track_stock = 1 AND stock <= low_stock_threshold
          ''',
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{_db.products},
        )
        .watchSingle()
        .map((QueryRow row) => row.read<int>('low_count'));
  }

  @override
  Future<List<Product>> getAllProducts({
    int? categoryId,
    String searchQuery = '',
    ProductStockFilter stockFilter = ProductStockFilter.all,
  }) async {
    final List<ProductRow> rows = await _buildFilteredQuery(
      categoryId: categoryId,
      searchQuery: searchQuery,
      stockFilter: stockFilter,
      limit: 100000,
    ).get();
    return rows.map(_toEntity).toList(growable: false);
  }

  @override
  Stream<void> watchProductsChanges() {
    return _db
        .tableUpdates(TableUpdateQuery.onTable(_db.products))
        .map((_) {});
  }

  @override
  Future<List<Product>> getByBarcode(String barcode) async {
    final List<ProductRow> rows = await (_db.select(_db.products)
          ..where(($ProductsTable t) => t.barcode.equals(barcode)))
        .get();
    return rows.map(_toEntity).toList(growable: false);
  }

  @override
  Future<Product?> getById(int id) async {
    final ProductRow? row = await (_db.select(_db.products)
          ..where(($ProductsTable t) => t.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : _toEntity(row);
  }

  Future<String?> _categorySyncIdFor(int? categoryId) async {
    if (categoryId == null) return null;
    final CategoryRow? cat = await (_db.select(_db.categories)
          ..where(($CategoriesTable t) => t.id.equals(categoryId)))
        .getSingleOrNull();
    return (cat != null && cat.syncId.isNotEmpty) ? cat.syncId : null;
  }

  @override
  Future<Result<Product>> addProduct(ProductInput input) async {
    final String cleanName = input.name.trim();
    if (cleanName.isEmpty || input.price <= 0) {
      return const ErrorResult<Product>(
        ValidationFailure('Product name and positive price are required'),
      );
    }

    try {
      final String? cleanBarcode =
          input.barcode?.trim().isEmpty ?? true ? null : input.barcode!.trim();
      final int wholesale =
          input.wholesalePrice > 0 ? input.wholesalePrice : input.price;
      final String syncId = SyncIdGenerator.newId();
      final String hlc = _db.nextHlc();
      final int stockVal = input.trackStock ? input.stock : 0;
      final int thresholdVal = input.trackStock ? input.lowStockThreshold : 0;

      late int id;
      await _db.transaction(() async {
        final String? categorySyncId =
            await _categorySyncIdFor(input.categoryId);
        id = await _db.into(_db.products).insert(
              ProductsCompanion.insert(
                name: cleanName,
                categoryId: Value<int?>(input.categoryId),
                price: input.price,
                wholesalePrice: wholesale,
                stock: Value<int>(stockVal),
                lowStockThreshold: Value<int>(thresholdVal),
                barcode: Value<String?>(cleanBarcode),
                trackStock: Value<bool>(input.trackStock),
                syncId: Value<String>(syncId),
                hlc: Value<String>(hlc),
                originDeviceId: Value<String>(_db.localDeviceId),
              ),
            );
        await _db.recordLocalSyncOp(
          opType: SyncOpType.productUpsert,
          entitySyncId: syncId,
          hlc: hlc,
          payload: <String, dynamic>{
            'syncId': syncId,
            'name': cleanName,
            'categorySyncId': categorySyncId,
            'price': input.price,
            'wholesalePrice': wholesale,
            'stock': stockVal,
            'lowStockThreshold': thresholdVal,
            'barcode': cleanBarcode,
            'trackStock': input.trackStock,
          },
        );
      });

      final Product? created = await getById(id);
      if (created == null) {
        return const ErrorResult<Product>(
          DatabaseFailure('Failed to reload created product'),
        );
      }
      return Success<Product>(created);
    } on Object catch (error) {
      return ErrorResult<Product>(DatabaseFailure(error.toString()));
    }
  }

  @override
  Future<Result<void>> updateProduct(int id, ProductInput input) async {
    final String cleanName = input.name.trim();
    if (cleanName.isEmpty || input.price <= 0) {
      return const ErrorResult<void>(
        ValidationFailure('Product name and positive price are required'),
      );
    }

    try {
      final String? cleanBarcode =
          input.barcode?.trim().isEmpty ?? true ? null : input.barcode!.trim();
      final int wholesale =
          input.wholesalePrice > 0 ? input.wholesalePrice : input.price;
      final int stockVal = input.trackStock ? input.stock : 0;
      final int thresholdVal = input.trackStock ? input.lowStockThreshold : 0;

      await _db.transaction(() async {
        final ProductRow? existing = await (_db.select(_db.products)
              ..where(($ProductsTable t) => t.id.equals(id)))
            .getSingleOrNull();
        if (existing == null) return;
        final String syncId = existing.syncId.isNotEmpty
            ? existing.syncId
            : SyncIdGenerator.newId();
        final String hlc = _db.nextHlc();
        final String? categorySyncId =
            await _categorySyncIdFor(input.categoryId);

        await (_db.update(_db.products)
              ..where(($ProductsTable t) => t.id.equals(id)))
            .write(
          ProductsCompanion(
            name: Value<String>(cleanName),
            categoryId: Value<int?>(input.categoryId),
            price: Value<int>(input.price),
            wholesalePrice: Value<int>(wholesale),
            stock: Value<int>(stockVal),
            lowStockThreshold: Value<int>(thresholdVal),
            barcode: Value<String?>(cleanBarcode),
            trackStock: Value<bool>(input.trackStock),
            syncId: Value<String>(syncId),
            hlc: Value<String>(hlc),
            originDeviceId: Value<String>(_db.localDeviceId),
          ),
        );

        await _db.recordLocalSyncOp(
          opType: SyncOpType.productUpsert,
          entitySyncId: syncId,
          hlc: hlc,
          payload: <String, dynamic>{
            'syncId': syncId,
            'name': cleanName,
            'categorySyncId': categorySyncId,
            'price': input.price,
            'wholesalePrice': wholesale,
            'stock': stockVal,
            'lowStockThreshold': thresholdVal,
            'barcode': cleanBarcode,
            'trackStock': input.trackStock,
          },
        );
      });
      return const Success<void>(null);
    } on Object catch (error) {
      return ErrorResult<void>(DatabaseFailure(error.toString()));
    }
  }

  @override
  Future<Result<void>> deleteProduct(int id) async {
    try {
      await _db.transaction(() async {
        final ProductRow? existing = await (_db.select(_db.products)
              ..where(($ProductsTable t) => t.id.equals(id)))
            .getSingleOrNull();
        await (_db.delete(_db.products)
              ..where(($ProductsTable t) => t.id.equals(id)))
            .go();
        if (existing != null && existing.syncId.isNotEmpty) {
          await _db.recordLocalSyncOp(
            opType: SyncOpType.productDelete,
            entitySyncId: existing.syncId,
            payload: <String, dynamic>{'syncId': existing.syncId},
          );
        }
      });
      return const Success<void>(null);
    } on Object catch (error) {
      return ErrorResult<void>(DatabaseFailure(error.toString()));
    }
  }

  @override
  Future<Result<void>> adjustStock({
    required int productId,
    required int delta,
    String reason = 'manual',
  }) async {
    try {
      await _db.transaction(() async {
        final ProductRow? row = await (_db.select(_db.products)
              ..where(($ProductsTable t) => t.id.equals(productId)))
            .getSingleOrNull();
        if (row == null || !row.trackStock) return;

        final int nextStock = math.max(0, row.stock + delta);
        final int appliedDelta = nextStock - row.stock;
        if (appliedDelta == 0) return;

        final String movementSyncId = SyncIdGenerator.newId();
        final String hlc = _db.nextHlc();
        final String nowIso = DateTime.now().toUtc().toIso8601String();

        await (_db.update(_db.products)
              ..where(($ProductsTable t) => t.id.equals(productId)))
            .write(ProductsCompanion(stock: Value<int>(nextStock)));

        await _db.into(_db.stockMovements).insert(
              StockMovementsCompanion.insert(
                productId: productId,
                delta: appliedDelta,
                reason: reason,
                createdAt: nowIso,
                syncId: Value<String>(movementSyncId),
                hlc: Value<String>(hlc),
                originDeviceId: Value<String>(_db.localDeviceId),
              ),
            );

        if (row.syncId.isNotEmpty) {
          await _db.recordLocalSyncOp(
            opType: SyncOpType.stockDelta,
            entitySyncId: movementSyncId,
            hlc: hlc,
            payload: <String, dynamic>{
              'movementSyncId': movementSyncId,
              'productSyncId': row.syncId,
              'delta': appliedDelta,
              'reason': reason,
              'createdAt': nowIso,
            },
          );
        }
      });
      return const Success<void>(null);
    } on Object catch (error) {
      return ErrorResult<void>(DatabaseFailure(error.toString()));
    }
  }

  @override
  Future<Result<int>> submitStockAdjustment({
    required int productId,
    required StockAdjustmentMode mode,
    required int quantity,
    String note = '',
  }) async {
    if (mode == StockAdjustmentMode.setExact && quantity < 0) {
      return const ErrorResult<int>(
        ValidationFailure('Stock cannot be negative'),
      );
    }
    if (mode != StockAdjustmentMode.setExact && quantity <= 0) {
      return const ErrorResult<int>(
        ValidationFailure('Adjustment quantity must be greater than zero'),
      );
    }

    try {
      late Result<int> outcome;
      await _db.transaction(() async {
        final ProductRow? row = await (_db.select(_db.products)
              ..where(($ProductsTable t) => t.id.equals(productId)))
            .getSingleOrNull();
        if (row == null) {
          outcome = const ErrorResult<int>(
            ValidationFailure('Product not found'),
          );
          return;
        }

        final int nextStock;
        final StockMovementKind kind;
        switch (mode) {
          case StockAdjustmentMode.restock:
            nextStock = row.stock + quantity;
            kind = StockMovementKind.restock;
          case StockAdjustmentMode.deduct:
            if (row.stock <= 0) {
              outcome = const ErrorResult<int>(
                ValidationFailure('Stock is already zero'),
              );
              return;
            }
            nextStock = math.max(0, row.stock - quantity);
            kind = StockMovementKind.deduct;
          case StockAdjustmentMode.setExact:
            nextStock = quantity;
            kind = StockMovementKind.opname;
        }

        final int appliedDelta = nextStock - row.stock;
        final String encodedReason =
            StockMovementReasonCodec.encode(kind, note: note);
        final String movementSyncId = SyncIdGenerator.newId();
        final String hlc = _db.nextHlc();
        final String nowIso = DateTime.now().toUtc().toIso8601String();

        await (_db.update(_db.products)
              ..where(($ProductsTable t) => t.id.equals(productId)))
            .write(ProductsCompanion(stock: Value<int>(nextStock)));

        await _db.into(_db.stockMovements).insert(
              StockMovementsCompanion.insert(
                productId: productId,
                delta: appliedDelta,
                reason: encodedReason,
                createdAt: nowIso,
                syncId: Value<String>(movementSyncId),
                hlc: Value<String>(hlc),
                originDeviceId: Value<String>(_db.localDeviceId),
              ),
            );

        if (row.syncId.isNotEmpty) {
          await _db.recordLocalSyncOp(
            opType: SyncOpType.stockDelta,
            entitySyncId: movementSyncId,
            hlc: hlc,
            payload: <String, dynamic>{
              'movementSyncId': movementSyncId,
              'productSyncId': row.syncId,
              'delta': appliedDelta,
              'reason': encodedReason,
              'createdAt': nowIso,
            },
          );
        }
        outcome = Success<int>(nextStock);
      });
      return outcome;
    } on Object catch (error) {
      return ErrorResult<int>(DatabaseFailure(error.toString()));
    }
  }

  @override
  Future<List<StockMovementRecord>> getStockMovements(
    int productId, {
    int limit = 100,
  }) async {
    final List<StockMovementRow> rows = await (_db.select(_db.stockMovements)
          ..where(($StockMovementsTable t) => t.productId.equals(productId))
          ..orderBy(<OrderingTerm Function($StockMovementsTable)>[
            ($StockMovementsTable t) => OrderingTerm.desc(t.createdAt),
            ($StockMovementsTable t) => OrderingTerm.desc(t.id),
          ])
          ..limit(limit))
        .get();
    return rows.map(_toStockMovement).toList(growable: false);
  }
}
