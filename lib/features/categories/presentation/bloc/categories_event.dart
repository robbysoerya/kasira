part of 'categories_bloc.dart';

sealed class CategoriesEvent extends Equatable {
  const CategoriesEvent();

  @override
  List<Object?> get props => <Object?>[];
}

final class CategoriesSubscriptionRequested extends CategoriesEvent {
  const CategoriesSubscriptionRequested();
}

final class CategoryAdded extends CategoriesEvent {
  const CategoryAdded(this.name);

  final String name;

  @override
  List<Object?> get props => <Object?>[name];
}

final class CategoryUpdated extends CategoriesEvent {
  const CategoryUpdated({required this.id, required this.name});

  final int id;
  final String name;

  @override
  List<Object?> get props => <Object?>[id, name];
}

final class CategoryDeleted extends CategoriesEvent {
  const CategoryDeleted(this.id);

  final int id;

  @override
  List<Object?> get props => <Object?>[id];
}
