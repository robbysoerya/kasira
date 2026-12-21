import '../../../../core/error/result.dart';
import '../entities/category.dart';

abstract interface class CategoryRepository {
  Stream<List<Category>> watchAll();
  Future<List<Category>> getAll();
  Future<Result<int>> addCategory(String name);
  Future<Result<void>> updateCategory(int id, String name);
  Future<Result<void>> deleteCategory(int id);
}
