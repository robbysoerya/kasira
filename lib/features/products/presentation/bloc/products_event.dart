part of 'products_bloc.dart';

sealed class ProductsEvent extends Equatable {
  const ProductsEvent();

  @override
  List<Object?> get props => <Object?>[];
}

final class ProductsStarted extends ProductsEvent {
  const ProductsStarted();
}

final class ProductsSearchChanged extends ProductsEvent {
  const ProductsSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => <Object?>[query];
}

final class ProductsStockFilterChanged extends ProductsEvent {
  const ProductsStockFilterChanged(this.filter);

  final ProductStockFilter filter;

  @override
  List<Object?> get props => <Object?>[filter];
}

final class ProductsLoadMoreRequested extends ProductsEvent {
  const ProductsLoadMoreRequested();
}

final class _ProductsTableChanged extends ProductsEvent {
  const _ProductsTableChanged();
}

final class ProductCreated extends ProductsEvent {
  const ProductCreated(this.input);

  final ProductInput input;

  @override
  List<Object?> get props => <Object?>[input];
}

final class ProductUpdated extends ProductsEvent {
  const ProductUpdated({required this.id, required this.input});

  final int id;
  final ProductInput input;

  @override
  List<Object?> get props => <Object?>[id, input];
}

final class ProductDeleted extends ProductsEvent {
  const ProductDeleted(this.id);

  final int id;

  @override
  List<Object?> get props => <Object?>[id];
}

final class ProductStockAdjusted extends ProductsEvent {
  const ProductStockAdjusted({required this.productId, required this.delta});

  final int productId;
  final int delta;

  @override
  List<Object?> get props => <Object?>[productId, delta];
}

final class ProductStockOpnameSubmitted extends ProductsEvent {
  const ProductStockOpnameSubmitted({
    required this.productId,
    required this.mode,
    required this.quantity,
    this.note = '',
  });

  final int productId;
  final StockAdjustmentMode mode;
  final int quantity;
  final String note;

  @override
  List<Object?> get props => <Object?>[productId, mode, quantity, note];
}
