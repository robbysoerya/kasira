import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_grouped_list.dart';
import '../../../../core/widgets/app_product_avatar.dart';
import '../../../lan_sync/presentation/widgets/lan_sync_status_widgets.dart';
import '../../domain/entities/category.dart';
import '../bloc/categories_bloc.dart';
import '../mixins/categories_page_mixin.dart';

/// Category management screen (standalone or embedded inside compact Products).
///
/// CRUD dialogs & feedback handlers live in [CategoriesPageMixin] (zero `setState`).
class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage>
    with CategoriesPageMixin {
  @override
  Widget build(BuildContext context) {
    final bool isReadOnly = LanSyncReader.watchIsClientReadOnly(context);
    final Widget body = Column(
      children: <Widget>[
        if (isReadOnly) const LanSyncReadOnlyBanner(),
        Expanded(
          child: BlocListener<CategoriesBloc, CategoriesState>(
            listenWhen: (CategoriesState prev, CategoriesState curr) =>
                prev.feedbackNonce != curr.feedbackNonce,
            listener: handleCategoriesFeedback,
            child: BlocBuilder<CategoriesBloc, CategoriesState>(
              buildWhen: (CategoriesState prev, CategoriesState curr) =>
                  prev.categories != curr.categories ||
                  prev.isLoading != curr.isLoading,
              builder: (BuildContext context, CategoriesState state) {
                if (state.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state.categories.isEmpty) {
                  return AppEmptyState(
                    icon: Icons.label_outline_rounded,
                    message: context.l10n.categoriesEmpty,
                    action: isReadOnly
                        ? null
                        : FilledButton.icon(
                            onPressed: () => openFormDialog(context),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: Text(context.l10n.categoriesAddFirst),
                          ),
                  );
                }

                final double hPad = context.screen.horizontalPadding;
                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    hPad,
                    AppSpacing.md,
                    hPad,
                    widget.embedded ? 92 : AppSpacing.xl,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: context.screen.contentMaxWidth,
                      ),
                      child: AppGroupedSection(
                        dividerIndent: 66,
                        children: <Widget>[
                          for (final Category category in state.categories)
                            InkWell(
                              onTap: isReadOnly
                                  ? null
                                  : () => openFormDialog(
                                        context,
                                        existing: category,
                                      ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: <Widget>[
                                    AppProductAvatar(
                                      name: AppFormatters.capitalize(
                                        category.name,
                                      ),
                                      seed: category.id,
                                      size: 38,
                                      borderRadius: 11,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(
                                      child: Text(
                                        AppFormatters.capitalize(category.name),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.subtitle,
                                      ),
                                    ),
                                    if (!isReadOnly) ...<Widget>[
                                      const SizedBox(width: AppSpacing.xs),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        tooltip: context.l10n.commonEdit,
                                        onPressed: () => openFormDialog(
                                          context,
                                          existing: category,
                                        ),
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 19,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        tooltip: context.l10n.commonDelete,
                                        onPressed: () => confirmDeleteCategory(
                                          context,
                                          category,
                                        ),
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 19,
                                          color: AppColors.danger,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );

    if (widget.embedded) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: body,
        floatingActionButton: isReadOnly
            ? null
            : FloatingActionButton.extended(
                backgroundColor: AppColors.ink,
                foregroundColor: Colors.white,
                elevation: 2,
                shape: const StadiumBorder(),
                onPressed: () => openFormDialog(context),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: Text(
                  context.l10n.commonAdd,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        title: Text(
          context.l10n.categoriesTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.headline,
        ),
        actions: <Widget>[
          if (!isReadOnly)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.md),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.ink,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: const StadiumBorder(),
                ),
                onPressed: () => openFormDialog(context),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(
                  context.l10n.commonAdd,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: body,
    );
  }
}

class CategoryFormDialog extends StatefulWidget {
  const CategoryFormDialog({
    required this.initialName,
    required this.isEditing,
    super.key,
  });

  final String initialName;
  final bool isEditing;

  @override
  State<CategoryFormDialog> createState() => _CategoryFormDialogState();
}

class _CategoryFormDialogState extends State<CategoryFormDialog> {
  late final TextEditingController _controller;
  final ValueNotifier<String?> _errorNotifier = ValueNotifier<String?>(null);

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    _errorNotifier.dispose();
    super.dispose();
  }

  void _submit() {
    final String value = _controller.text.trim();
    if (value.isEmpty) {
      _errorNotifier.value = context.l10n.commonRequiredField;
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.isEditing
            ? context.l10n.categoriesEditTitle
            : context.l10n.categoriesAddTitle,
      ),
      content: SizedBox(
        width: context.screen.dialogMaxWidth.clamp(280.0, 420.0),
        child: SingleChildScrollView(
          child: ValueListenableBuilder<String?>(
            valueListenable: _errorNotifier,
            builder: (_, String? error, _) {
              return TextField(
                controller: _controller,
                autofocus: true,
                textInputAction: TextInputAction.done,
                onChanged: (_) => _errorNotifier.value = null,
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: context.l10n.categoriesNameLabel,
                  hintText: context.l10n.categoriesNameHint,
                  errorText: error,
                ),
              );
            },
          ),
        ),
      ),
      actions: <Widget>[
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(context.l10n.commonSave),
        ),
      ],
    );
  }
}
