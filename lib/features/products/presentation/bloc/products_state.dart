part of 'products_bloc.dart';

enum ProductsFeedbackType { none, added, updated, deleted, stockAdjusted, error }

class ProductsState extends Equatable {
  const ProductsState({
    this.products = const <Product>[],
    this.searchQuery = '',
    this.stockFilter = ProductStockFilter.all,
    this.lowStockCount = 0,
    this.outOfStockCount = 0,
    this.hasMore = false,
    this.isLoading = true,
    this.isLoadingMore = false,
    this.feedbackType = ProductsFeedbackType.none,
    this.failure,
    this.feedbackNonce = 0,
  });

  final List<Product> products;
  final String searchQuery;
  final ProductStockFilter stockFilter;
  final int lowStockCount;
  final int outOfStockCount;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final ProductsFeedbackType feedbackType;
  final Failure? failure;
  final int feedbackNonce;

  bool get canLoadMore => hasMore && !isLoading && !isLoadingMore;

  ProductsState copyWith({
    List<Product>? products,
    String? searchQuery,
    ProductStockFilter? stockFilter,
    int? lowStockCount,
    int? outOfStockCount,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    ProductsFeedbackType? feedbackType,
    Failure? failure,
    bool clearFailure = false,
    int? feedbackNonce,
  }) {
    return ProductsState(
      products: products ?? this.products,
      searchQuery: searchQuery ?? this.searchQuery,
      stockFilter: stockFilter ?? this.stockFilter,
      lowStockCount: lowStockCount ?? this.lowStockCount,
      outOfStockCount: outOfStockCount ?? this.outOfStockCount,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      feedbackType: feedbackType ?? this.feedbackType,
      failure: clearFailure ? null : (failure ?? this.failure),
      feedbackNonce: feedbackNonce ?? this.feedbackNonce,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        products,
        searchQuery,
        stockFilter,
        lowStockCount,
        outOfStockCount,
        hasMore,
        isLoading,
        isLoadingMore,
        feedbackType,
        failure,
        feedbackNonce,
      ];
}
