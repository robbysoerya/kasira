import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../lan_sync/data/services/hlc_clock.dart';
import '../../../lan_sync/domain/entities/lan_sync_models.dart';
import '../../domain/entities/category.dart';
import '../../domain/repositories/category_repository.dart';

class CategoryRepositoryImpl implements CategoryRepository {
  CategoryRepositoryImpl(this._db);

  final AppDatabase _db;

  Category _toEntity(CategoryRow row) {
    return Category(id: row.id, name: row.name);
  }

  @override
  Stream<List<Category>> watchAll() {
    final SimpleSelectStatement<$CategoriesTable, CategoryRow> query =
        _db.select(_db.categories)
          ..orderBy(<OrderingTerm Function($CategoriesTable)>[
            ($CategoriesTable t) => OrderingTerm.asc(t.name),
          ]);
    return query.watch().map((List<CategoryRow> rows) =>
        rows.map(_toEntity).toList(growable: false));
  }

  @override
  Future<List<Category>> getAll() async {
    final List<CategoryRow> rows = await (_db.select(_db.categories)
          ..orderBy(<OrderingTerm Function($CategoriesTable)>[
            ($CategoriesTable t) => OrderingTerm.asc(t.name),
          ]))
        .get();
    return rows.map(_toEntity).toList(growable: false);
  }

  @override
  Future<Result<int>> addCategory(String name) async {
    final String normalized = name.trim().toLowerCase();
    if (normalized.isEmpty) {
      return const ErrorResult<int>(ValidationFailure('Category name is empty'));
    }
    try {
      final String syncId = SyncIdGenerator.newId();
      final String hlc = _db.nextHlc();
      late int id;
      await _db.transaction(() async {
        id = await _db.into(_db.categories).insert(
              CategoriesCompanion.insert(
                name: normalized,
                syncId: Value<String>(syncId),
                hlc: Value<String>(hlc),
                originDeviceId: Value<String>(_db.localDeviceId),
              ),
            );
        await _db.recordLocalSyncOp(
          opType: SyncOpType.categoryUpsert,
          entitySyncId: syncId,
          hlc: hlc,
          payload: <String, dynamic>{
            'syncId': syncId,
            'name': normalized,
          },
        );
      });
      return Success<int>(id);
    } on Object catch (error) {
      return ErrorResult<int>(DatabaseFailure(error.toString()));
    }
  }

  @override
  Future<Result<void>> updateCategory(int id, String name) async {
    final String normalized = name.trim().toLowerCase();
    if (normalized.isEmpty) {
      return const ErrorResult<void>(ValidationFailure('Category name is empty'));
    }
    try {
      await _db.transaction(() async {
        final CategoryRow? existing = await (_db.select(_db.categories)
              ..where(($CategoriesTable t) => t.id.equals(id)))
            .getSingleOrNull();
        if (existing == null) return;
        final String syncId =
            existing.syncId.isNotEmpty ? existing.syncId : SyncIdGenerator.newId();
        final String hlc = _db.nextHlc();
        await (_db.update(_db.categories)
              ..where(($CategoriesTable t) => t.id.equals(id)))
            .write(
          CategoriesCompanion(
            name: Value<String>(normalized),
            syncId: Value<String>(syncId),
            hlc: Value<String>(hlc),
            originDeviceId: Value<String>(_db.localDeviceId),
          ),
        );
        await _db.recordLocalSyncOp(
          opType: SyncOpType.categoryUpsert,
          entitySyncId: syncId,
          hlc: hlc,
          payload: <String, dynamic>{
            'syncId': syncId,
            'name': normalized,
          },
        );
      });
      return const Success<void>(null);
    } on Object catch (error) {
      return ErrorResult<void>(DatabaseFailure(error.toString()));
    }
  }

  @override
  Future<Result<void>> deleteCategory(int id) async {
    try {
      late Result<void> outcome;
      await _db.transaction(() async {
        final Expression<int> countExp = _db.products.id.count();
        final JoinedSelectStatement<$ProductsTable, ProductRow> countQuery =
            _db.selectOnly(_db.products)
              ..addColumns(<Expression<Object>>[countExp])
              ..where(_db.products.categoryId.equals(id));
        final int linkedCount =
            (await countQuery.map((TypedResult row) => row.read(countExp)).getSingle()) ??
                0;

        if (linkedCount > 0) {
          outcome = ErrorResult<void>(CategoryInUseFailure(linkedCount));
          return;
        }

        final CategoryRow? existing = await (_db.select(_db.categories)
              ..where(($CategoriesTable t) => t.id.equals(id)))
            .getSingleOrNull();
        await (_db.delete(_db.categories)
              ..where(($CategoriesTable t) => t.id.equals(id)))
            .go();
        if (existing != null && existing.syncId.isNotEmpty) {
          await _db.recordLocalSyncOp(
            opType: SyncOpType.categoryDelete,
            entitySyncId: existing.syncId,
            payload: <String, dynamic>{'syncId': existing.syncId},
          );
        }
        outcome = const Success<void>(null);
      });
      return outcome;
    } on Object catch (error) {
      return ErrorResult<void>(DatabaseFailure(error.toString()));
    }
  }
}
