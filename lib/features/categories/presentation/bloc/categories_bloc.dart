import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/category.dart';
import '../../domain/repositories/category_repository.dart';

part 'categories_event.dart';
part 'categories_state.dart';

class CategoriesBloc extends Bloc<CategoriesEvent, CategoriesState> {
  CategoriesBloc({required this._repository})
      : super(const CategoriesState()) {
    on<CategoriesSubscriptionRequested>(_onSubscriptionRequested);
    on<CategoryAdded>(_onAdded);
    on<CategoryUpdated>(_onUpdated);
    on<CategoryDeleted>(_onDeleted);
  }

  final CategoryRepository _repository;

  Future<void> _onSubscriptionRequested(
    CategoriesSubscriptionRequested event,
    Emitter<CategoriesState> emit,
  ) async {
    await emit.forEach<List<Category>>(
      _repository.watchAll(),
      onData: (List<Category> items) => state.copyWith(
        categories: items,
        isLoading: false,
      ),
    );
  }

  Future<void> _onAdded(
    CategoryAdded event,
    Emitter<CategoriesState> emit,
  ) async {
    final Result<int> result = await _repository.addCategory(event.name);
    result.fold(
      onSuccess: (_) => emit(
        state.copyWith(
          feedbackType: CategoryFeedbackType.added,
          clearFailure: true,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          feedbackType: CategoryFeedbackType.error,
          failure: failure,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onUpdated(
    CategoryUpdated event,
    Emitter<CategoriesState> emit,
  ) async {
    final Result<void> result =
        await _repository.updateCategory(event.id, event.name);
    result.fold(
      onSuccess: (_) => emit(
        state.copyWith(
          feedbackType: CategoryFeedbackType.updated,
          clearFailure: true,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          feedbackType: CategoryFeedbackType.error,
          failure: failure,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onDeleted(
    CategoryDeleted event,
    Emitter<CategoriesState> emit,
  ) async {
    final Result<void> result = await _repository.deleteCategory(event.id);
    result.fold(
      onSuccess: (_) => emit(
        state.copyWith(
          feedbackType: CategoryFeedbackType.deleted,
          clearFailure: true,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          feedbackType: CategoryFeedbackType.error,
          failure: failure,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }
}
