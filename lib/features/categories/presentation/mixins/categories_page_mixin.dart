import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/failure_l10n.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/widgets/app_confirm_dialog.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../domain/entities/category.dart';
import '../bloc/categories_bloc.dart';
import '../pages/categories_page.dart';

/// CRUD dialog openers and toast feedback handling for [CategoriesPage].
mixin CategoriesPageMixin on State<CategoriesPage> {
  @protected
  void handleCategoriesFeedback(BuildContext context, CategoriesState state) {
    switch (state.feedbackType) {
      case CategoryFeedbackType.added:
        AppToast.show(
          context,
          context.l10n.categoriesAdded,
          type: ToastType.success,
        );
      case CategoryFeedbackType.updated:
        AppToast.show(
          context,
          context.l10n.categoriesUpdated,
          type: ToastType.success,
        );
      case CategoryFeedbackType.deleted:
        AppToast.show(
          context,
          context.l10n.categoriesDeleted,
          type: ToastType.success,
        );
      case CategoryFeedbackType.error:
        final failure = state.failure;
        if (failure != null) {
          AppToast.show(
            context,
            failure.toLocalizedMessage(context.l10n),
            type: ToastType.error,
          );
        }
      case CategoryFeedbackType.none:
        break;
    }
  }

  @protected
  Future<void> openFormDialog(
    BuildContext context, {
    Category? existing,
  }) async {
    final String? result = await showDialog<String>(
      context: context,
      builder: (_) => CategoryFormDialog(
        initialName: existing != null
            ? AppFormatters.capitalize(existing.name)
            : '',
        isEditing: existing != null,
      ),
    );

    if (result == null || result.trim().isEmpty || !context.mounted) return;
    final CategoriesBloc bloc = context.read<CategoriesBloc>();
    if (existing != null) {
      bloc.add(CategoryUpdated(id: existing.id, name: result));
    } else {
      bloc.add(CategoryAdded(result));
    }
  }

  @protected
  Future<void> confirmDeleteCategory(
    BuildContext context,
    Category category,
  ) async {
    final bool confirmed = await AppConfirmDialog.show(
      context,
      title: context.l10n.categoriesDeleteTitle,
      message:
          '${context.l10n.categoriesDeleteConfirm(AppFormatters.capitalize(category.name))}\n${context.l10n.commonActionCannotBeUndone}',
      confirmLabel: context.l10n.commonConfirmDelete,
      isDestructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (confirmed && context.mounted) {
      context.read<CategoriesBloc>().add(CategoryDeleted(category.id));
    }
  }
}
