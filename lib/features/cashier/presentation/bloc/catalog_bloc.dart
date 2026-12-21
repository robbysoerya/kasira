import 'dart:async';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/pagination/paginated_result.dart';
import '../../../products/domain/entities/product.dart';
import '../../../products/domain/repositories/product_repository.dart';
import '../../../settings/domain/entities/app_settings.dart';

part 'catalog_event.dart';
part 'catalog_state.dart';

class CatalogBloc extends Bloc<CatalogEvent, CatalogState> {
  CatalogBloc({required this._productRepository})
      : super(const CatalogState()) {
    on<CatalogStarted>(_onStarted);
    on<CatalogCategorySelected>(_onCategorySelected);
    on<CatalogSearchChanged>(_onSearchChanged);
    on<CatalogLoadMoreRequested>(_onLoadMore);
    on<CatalogBarcodeSubmitted>(_onBarcodeSubmitted);
    on<CatalogQuickProductCreated>(_onQuickProductCreated);
    on<_CatalogTableChanged>(_onTableChanged);
  }

  final ProductRepository _productRepository;
  StreamSubscription<void>? _changesSub;
  int _generation = 0;
  String _lastScannedCode = '';
  DateTime _lastScannedAt = DateTime.fromMillisecondsSinceEpoch(0);

  void _ensureWatchingChanges() {
    if (_changesSub != null) return;
    _changesSub = _productRepository
        .watchProductsChanges()
        .listen((_) => add(const _CatalogTableChanged()));
  }

  Future<void> _loadFirstPage(
    Emitter<CatalogState> emit, {
    required int? categoryId,
    required String query,
    required bool showLoading,
  }) async {
    final int gen = ++_generation;
    emit(
      state.copyWith(
        activeCategoryId: categoryId,
        clearCategory: categoryId == null,
        searchQuery: query,
        hasMore: false,
        isLoading: showLoading,
        isLoadingMore: false,
      ),
    );

    final PaginatedResult<Product> page =
        await _productRepository.getFilteredPage(
      categoryId: categoryId,
      searchQuery: query,
      limit: AppConstants.defaultPageSize,
      offset: 0,
    );
    if (gen != _generation) return;

    emit(
      state.copyWith(
        products: page.items,
        hasMore: page.hasMore,
        isLoading: false,
        isLoadingMore: false,
      ),
    );
  }

  Future<void> _onStarted(
    CatalogStarted event,
    Emitter<CatalogState> emit,
  ) async {
    _ensureWatchingChanges();
    await _loadFirstPage(
      emit,
      categoryId: state.activeCategoryId,
      query: state.searchQuery,
      showLoading: true,
    );
  }

  Future<void> _onCategorySelected(
    CatalogCategorySelected event,
    Emitter<CatalogState> emit,
  ) async {
    await _loadFirstPage(
      emit,
      categoryId: event.categoryId,
      query: state.searchQuery,
      showLoading: false,
    );
  }

  Future<void> _onSearchChanged(
    CatalogSearchChanged event,
    Emitter<CatalogState> emit,
  ) async {
    await _loadFirstPage(
      emit,
      categoryId: state.activeCategoryId,
      query: event.query,
      showLoading: false,
    );
  }

  Future<void> _onLoadMore(
    CatalogLoadMoreRequested event,
    Emitter<CatalogState> emit,
  ) async {
    if (!state.canLoadMore) return;
    final int gen = _generation;
    emit(state.copyWith(isLoadingMore: true));

    final PaginatedResult<Product> nextPage =
        await _productRepository.getFilteredPage(
      categoryId: state.activeCategoryId,
      searchQuery: state.searchQuery,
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
    _CatalogTableChanged event,
    Emitter<CatalogState> emit,
  ) async {
    if (state.isLoading) return;
    final int gen = ++_generation;
    final int loadedCount =
        math.max(AppConstants.defaultPageSize, state.products.length);

    final PaginatedResult<Product> refreshed =
        await _productRepository.getFilteredPage(
      categoryId: state.activeCategoryId,
      searchQuery: state.searchQuery,
      limit: loadedCount,
      offset: 0,
    );
    if (gen != _generation) return;

    emit(
      state.copyWith(
        products: refreshed.items,
        hasMore: refreshed.hasMore,
        isLoading: false,
        isLoadingMore: false,
      ),
    );
  }

  Future<void> _onBarcodeSubmitted(
    CatalogBarcodeSubmitted event,
    Emitter<CatalogState> emit,
  ) async {
    final String code = event.code.trim();
    if (code.isEmpty) return;

    final DateTime now = DateTime.now();
    if (_lastScannedCode == code &&
        now.difference(_lastScannedAt) < AppConstants.barcodeDebounceDuration) {
      return;
    }
    _lastScannedCode = code;
    _lastScannedAt = now;

    final List<Product> matches = await _productRepository.getByBarcode(code);
    if (matches.isEmpty) {
      emit(
        state.copyWith(
          scanOutcome: event.unknownAction == UnknownBarcodeAction.reject
              ? BarcodeUnknownRejected(code)
              : BarcodeUnknownPromptCreate(code),
          scanNonce: state.scanNonce + 1,
        ),
      );
      return;
    }
    if (matches.length == 1) {
      emit(
        state.copyWith(
          scanOutcome: BarcodeSingleMatch(matches.first),
          scanNonce: state.scanNonce + 1,
        ),
      );
      return;
    }
    emit(
      state.copyWith(
        scanOutcome: BarcodeMultipleMatches(barcode: code, products: matches),
        scanNonce: state.scanNonce + 1,
      ),
    );
  }

  Future<void> _onQuickProductCreated(
    CatalogQuickProductCreated event,
    Emitter<CatalogState> emit,
  ) async {
    final result = await _productRepository.addProduct(event.input);
    result.fold(
      onSuccess: (Product created) => emit(
        state.copyWith(
          scanOutcome: BarcodeSingleMatch(created),
          scanNonce: state.scanNonce + 1,
        ),
      ),
      onFailure: (_) {},
    );
  }

  @override
  Future<void> close() async {
    await _changesSub?.cancel();
    return super.close();
  }
}
