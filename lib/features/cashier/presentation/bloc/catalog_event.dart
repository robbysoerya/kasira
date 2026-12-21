part of 'catalog_bloc.dart';

sealed class CatalogEvent extends Equatable {
  const CatalogEvent();

  @override
  List<Object?> get props => <Object?>[];
}

final class CatalogStarted extends CatalogEvent {
  const CatalogStarted();
}

final class CatalogCategorySelected extends CatalogEvent {
  const CatalogCategorySelected(this.categoryId);

  final int? categoryId;

  @override
  List<Object?> get props => <Object?>[categoryId];
}

final class CatalogSearchChanged extends CatalogEvent {
  const CatalogSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => <Object?>[query];
}

final class CatalogLoadMoreRequested extends CatalogEvent {
  const CatalogLoadMoreRequested();
}

final class CatalogBarcodeSubmitted extends CatalogEvent {
  const CatalogBarcodeSubmitted({
    required this.code,
    required this.unknownAction,
  });

  final String code;
  final UnknownBarcodeAction unknownAction;

  @override
  List<Object?> get props => <Object?>[code, unknownAction];
}

final class CatalogQuickProductCreated extends CatalogEvent {
  const CatalogQuickProductCreated(this.input);

  final ProductInput input;

  @override
  List<Object?> get props => <Object?>[input];
}

final class _CatalogTableChanged extends CatalogEvent {
  const _CatalogTableChanged();
}
