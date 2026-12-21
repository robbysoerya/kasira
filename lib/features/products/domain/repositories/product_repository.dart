import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/result.dart';
import '../../../../core/pagination/paginated_result.dart';
import '../entities/product.dart';
import '../entities/stock_movement.dart';

abstract interface class ProductRepository {
  Stream<List<Product>> watchFiltered({
    int? categoryId,
    String searchQuery = '',
    ProductStockFilter stockFilter = ProductStockFilter.all,
    int limit = AppConstants.defaultPageSize,
  });

  Future<PaginatedResult<Product>> getFilteredPage({
    int? categoryId,
    String searchQuery = '',
    ProductStockFilter stockFilter = ProductStockFilter.all,
    int limit = AppConstants.defaultPageSize,
    int offset = 0,
  });

  Future<StockHealthSummary> getStockHealthSummary();
  Stream<int> watchLowStockCount();
  Future<List<Product>> getAllProducts({
    int? categoryId,
    String searchQuery = '',
    ProductStockFilter stockFilter = ProductStockFilter.all,
  });

  Stream<void> watchProductsChanges();

  Future<List<Product>> getByBarcode(String barcode);
  Future<Product?> getById(int id);
  Future<Result<Product>> addProduct(ProductInput input);
  Future<Result<void>> updateProduct(int id, ProductInput input);
  Future<Result<void>> deleteProduct(int id);
  Future<Result<void>> adjustStock({
    required int productId,
    required int delta,
    String reason = 'manual',
  });
  Future<Result<int>> submitStockAdjustment({
    required int productId,
    required StockAdjustmentMode mode,
    required int quantity,
    String note = '',
  });
  Future<List<StockMovementRecord>> getStockMovements(
    int productId, {
    int limit = 100,
  });
}
