part of 'categories_bloc.dart';

enum CategoryFeedbackType { none, added, updated, deleted, error }

class CategoriesState extends Equatable {
  const CategoriesState({
    this.categories = const <Category>[],
    this.isLoading = true,
    this.feedbackType = CategoryFeedbackType.none,
    this.failure,
    this.feedbackNonce = 0,
  });

  final List<Category> categories;
  final bool isLoading;
  final CategoryFeedbackType feedbackType;
  final Failure? failure;
  final int feedbackNonce;

  CategoriesState copyWith({
    List<Category>? categories,
    bool? isLoading,
    CategoryFeedbackType? feedbackType,
    Failure? failure,
    bool clearFailure = false,
    int? feedbackNonce,
  }) {
    return CategoriesState(
      categories: categories ?? this.categories,
      isLoading: isLoading ?? this.isLoading,
      feedbackType: feedbackType ?? this.feedbackType,
      failure: clearFailure ? null : (failure ?? this.failure),
      feedbackNonce: feedbackNonce ?? this.feedbackNonce,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        categories,
        isLoading,
        feedbackType,
        failure,
        feedbackNonce,
      ];
}
