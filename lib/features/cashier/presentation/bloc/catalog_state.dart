part of 'catalog_bloc.dart';

sealed class BarcodeScanOutcome extends Equatable {
  const BarcodeScanOutcome();

  @override
  List<Object?> get props => <Object?>[];
}

final class BarcodeSingleMatch extends BarcodeScanOutcome {
  const BarcodeSingleMatch(this.product);

  final Product product;

  @override
  List<Object?> get props => <Object?>[product];
}

final class BarcodeMultipleMatches extends BarcodeScanOutcome {
  const BarcodeMultipleMatches({
    required this.barcode,
    required this.products,
  });

  final String barcode;
  final List<Product> products;

  @override
  List<Object?> get props => <Object?>[barcode, products];
}

final class BarcodeUnknownPromptCreate extends BarcodeScanOutcome {
  const BarcodeUnknownPromptCreate(this.barcode);

  final String barcode;

  @override
  List<Object?> get props => <Object?>[barcode];
}

final class BarcodeUnknownRejected extends BarcodeScanOutcome {
  const BarcodeUnknownRejected(this.barcode);

  final String barcode;

  @override
  List<Object?> get props => <Object?>[barcode];
}

class CatalogState extends Equatable {
  const CatalogState({
    this.products = const <Product>[],
    this.activeCategoryId,
    this.searchQuery = '',
    this.hasMore = false,
    this.isLoading = true,
    this.isLoadingMore = false,
    this.scanOutcome,
    this.scanNonce = 0,
  });

  final List<Product> products;
  final int? activeCategoryId;
  final String searchQuery;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final BarcodeScanOutcome? scanOutcome;
  final int scanNonce;

  bool get canLoadMore => hasMore && !isLoading && !isLoadingMore;

  CatalogState copyWith({
    List<Product>? products,
    int? activeCategoryId,
    bool clearCategory = false,
    String? searchQuery,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    BarcodeScanOutcome? scanOutcome,
    int? scanNonce,
  }) {
    return CatalogState(
      products: products ?? this.products,
      activeCategoryId: clearCategory
          ? null
          : (activeCategoryId ?? this.activeCategoryId),
      searchQuery: searchQuery ?? this.searchQuery,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      scanOutcome: scanOutcome ?? this.scanOutcome,
      scanNonce: scanNonce ?? this.scanNonce,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        products,
        activeCategoryId,
        searchQuery,
        hasMore,
        isLoading,
        isLoadingMore,
        scanOutcome,
        scanNonce,
      ];
}
