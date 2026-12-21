import 'dart:async';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../../core/pagination/paginated_result.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/stock_movement.dart';
import '../../domain/repositories/product_repository.dart';

export '../../domain/entities/stock_movement.dart';

part 'products_event.dart';
part 'products_state.dart';

class ProductsBloc extends Bloc<ProductsEvent, ProductsState> {
  ProductsBloc({required this._repository}) : super(const ProductsState()) {
    on<ProductsStarted>(_onStarted);
    on<ProductsSearchChanged>(_onSearchChanged);
    on<ProductsStockFilterChanged>(_onStockFilterChanged);
    on<ProductsLoadMoreRequested>(_onLoadMore);
    on<_ProductsTableChanged>(_onTableChanged);
    on<ProductCreated>(_onCreated);
    on<ProductUpdated>(_onUpdated);
    on<ProductDeleted>(_onDeleted);
    on<ProductStockAdjusted>(_onStockAdjusted);
    on<ProductStockOpnameSubmitted>(_onStockOpnameSubmitted);
  }

  final ProductRepository _repository;
  StreamSubscription<void>? _changesSub;
  int _generation = 0;

  Future<List<StockMovementRecord>> fetchStockMovements(
    int productId, {
    int limit = 100,
  }) {
    return _repository.getStockMovements(productId, limit: limit);
  }

  Future<List<Product>> fetchProductsForExport() {
    return _repository.getAllProducts(
      searchQuery: state.searchQuery,
      stockFilter: state.stockFilter,
    );
  }

  void _ensureWatchingChanges() {
    if (_changesSub != null) return;
    _changesSub = _repository
        .watchProductsChanges()
        .listen((_) => add(const _ProductsTableChanged()));
  }

  Future<void> _loadFirstPage(
    Emitter<ProductsState> emit, {
    required String query,
    required ProductStockFilter stockFilter,
    required bool showLoading,
  }) async {
    final int gen = ++_generation;
    emit(
      state.copyWith(
        searchQuery: query,
        stockFilter: stockFilter,
        hasMore: false,
        isLoading: showLoading,
        isLoadingMore: false,
      ),
    );

    final (
      PaginatedResult<Product> page,
      StockHealthSummary health,
    ) = await (
      _repository.getFilteredPage(
        searchQuery: query,
        stockFilter: stockFilter,
        limit: AppConstants.defaultPageSize,
        offset: 0,
      ),
      _repository.getStockHealthSummary(),
    ).wait;
    if (gen != _generation) return;

    emit(
      state.copyWith(
        products: page.items,
        lowStockCount: health.lowStockCount,
        outOfStockCount: health.outOfStockCount,
        hasMore: page.hasMore,
        isLoading: false,
        isLoadingMore: false,
      ),
    );
  }

  Future<void> _onStarted(
    ProductsStarted event,
    Emitter<ProductsState> emit,
  ) async {
    _ensureWatchingChanges();
    await _loadFirstPage(
      emit,
      query: state.searchQuery,
      stockFilter: state.stockFilter,
      showLoading: true,
    );
  }

  Future<void> _onSearchChanged(
    ProductsSearchChanged event,
    Emitter<ProductsState> emit,
  ) async {
    await _loadFirstPage(
      emit,
      query: event.query,
      stockFilter: state.stockFilter,
      showLoading: false,
    );
  }

  Future<void> _onStockFilterChanged(
    ProductsStockFilterChanged event,
    Emitter<ProductsState> emit,
  ) async {
    await _loadFirstPage(
      emit,
      query: state.searchQuery,
      stockFilter: event.filter,
      showLoading: false,
    );
  }

  Future<void> _onLoadMore(
    ProductsLoadMoreRequested event,
    Emitter<ProductsState> emit,
  ) async {
    if (!state.canLoadMore) return;
    final int gen = _generation;
    emit(state.copyWith(isLoadingMore: true));

    final PaginatedResult<Product> nextPage = await _repository.getFilteredPage(
      searchQuery: state.searchQuery,
      stockFilter: state.stockFilter,
      limit: AppConstants.defaultPageSize,
      offset: state.products.length,
    );
    if (gen != _generation) return;

    emit(
      state.copyWith(
        products: <Product>[...state.products, ...nextPage.items],
        hasMore: nextPage.hasMore,
        isLoadingMore: false,
      ),
    );
  }

  Future<void> _onTableChanged(
    _ProductsTableChanged event,
    Emitter<ProductsState> emit,
  ) async {
    if (state.isLoading) return;
    final int gen = ++_generation;
    final int loadedCount =
        math.max(AppConstants.defaultPageSize, state.products.length);

    final (
      PaginatedResult<Product> refreshed,
      StockHealthSummary health,
    ) = await (
      _repository.getFilteredPage(
        searchQuery: state.searchQuery,
        stockFilter: state.stockFilter,
        limit: loadedCount,
        offset: 0,
      ),
      _repository.getStockHealthSummary(),
    ).wait;
    if (gen != _generation) return;

    emit(
      state.copyWith(
        products: refreshed.items,
        lowStockCount: health.lowStockCount,
        outOfStockCount: health.outOfStockCount,
        hasMore: refreshed.hasMore,
        isLoading: false,
        isLoadingMore: false,
      ),
    );
  }

  Future<void> _onCreated(
    ProductCreated event,
    Emitter<ProductsState> emit,
  ) async {
    final Result<Product> result = await _repository.addProduct(event.input);
    result.fold(
      onSuccess: (_) => emit(
        state.copyWith(
          feedbackType: ProductsFeedbackType.added,
          clearFailure: true,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          feedbackType: ProductsFeedbackType.error,
          failure: failure,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onUpdated(
    ProductUpdated event,
    Emitter<ProductsState> emit,
  ) async {
    final Result<void> result =
        await _repository.updateProduct(event.id, event.input);
    result.fold(
      onSuccess: (_) => emit(
        state.copyWith(
          feedbackType: ProductsFeedbackType.updated,
          clearFailure: true,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          feedbackType: ProductsFeedbackType.error,
          failure: failure,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onDeleted(
    ProductDeleted event,
    Emitter<ProductsState> emit,
  ) async {
    final Result<void> result = await _repository.deleteProduct(event.id);
    result.fold(
      onSuccess: (_) => emit(
        state.copyWith(
          feedbackType: ProductsFeedbackType.deleted,
          clearFailure: true,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          feedbackType: ProductsFeedbackType.error,
          failure: failure,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onStockAdjusted(
    ProductStockAdjusted event,
    Emitter<ProductsState> emit,
  ) async {
    final Result<void> result = await _repository.adjustStock(
      productId: event.productId,
      delta: event.delta,
      reason: event.delta > 0 ? 'restock' : 'deduct',
    );
    result.fold(
      onSuccess: (_) {},
      onFailure: (Failure failure) => emit(
        state.copyWith(
          feedbackType: ProductsFeedbackType.error,
          failure: failure,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onStockOpnameSubmitted(
    ProductStockOpnameSubmitted event,
    Emitter<ProductsState> emit,
  ) async {
    final Result<int> result = await _repository.submitStockAdjustment(
      productId: event.productId,
      mode: event.mode,
      quantity: event.quantity,
      note: event.note,
    );
    result.fold(
      onSuccess: (_) => emit(
        state.copyWith(
          feedbackType: ProductsFeedbackType.stockAdjusted,
          clearFailure: true,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          feedbackType: ProductsFeedbackType.error,
          failure: failure,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _changesSub?.cancel();
    return super.close();
  }
}
