import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_product_avatar.dart';
import '../../../../core/widgets/app_search_field.dart';
import '../../../../core/widgets/app_sheet_header.dart';
import '../../domain/entities/category.dart';

/// Distinguishes selecting the null/reset option (`categoryId == null`) from
/// dismissing the sheet without making a selection.
class CategoryPickerResult {
  const CategoryPickerResult(this.categoryId);

  final int? categoryId;
}

/// Searchable, compact-height multi-column category picker bottom sheet used by
/// both Cashier filtering and the Product form selector.
///
/// Uses [StatefulWidget] strictly for controller & [ValueNotifier] lifecycle;
/// zero `setState` calls exist in this widget.
class CategoryPickerSheet extends StatefulWidget {
  const CategoryPickerSheet({
    required this.categories,
    required this.selectedCategoryId,
    super.key,
    this.nullOptionLabel,
    this.nullOptionIcon = Icons.apps_rounded,
  });

  final List<Category> categories;
  final int? selectedCategoryId;
  final String? nullOptionLabel;
  final IconData nullOptionIcon;

  static Future<CategoryPickerResult?> show(
    BuildContext context, {
    required List<Category> categories,
    required int? selectedCategoryId,
    String? nullOptionLabel,
    IconData nullOptionIcon = Icons.apps_rounded,
  }) {
    return showModalBottomSheet<CategoryPickerResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 540),
      builder: (_) => CategoryPickerSheet(
        categories: categories,
        selectedCategoryId: selectedCategoryId,
        nullOptionLabel: nullOptionLabel,
        nullOptionIcon: nullOptionIcon,
      ),
    );
  }

  @override
  State<CategoryPickerSheet> createState() => _CategoryPickerSheetState();
}

class _CategoryPickerSheetState extends State<CategoryPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  final ValueNotifier<String> _queryNotifier = ValueNotifier<String>('');

  @override
  void dispose() {
    _searchController.dispose();
    _queryNotifier.dispose();
    super.dispose();
  }

  void _select(int? categoryId) {
    HapticFeedback.selectionClick();
    Navigator.of(context).pop(CategoryPickerResult(categoryId));
  }

  @override
  Widget build(BuildContext context) {
    final double keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final double textScale =
        (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(1.0, 1.6);
    final String resetLabel = widget.nullOptionLabel ?? context.l10n.commonAll;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.md + keyboardInset,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.65,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AppSheetHeader(
                title: context.l10n.categoriesTitle,
                trailing: Material(
                  color: AppColors.surfaceSecondary,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    child: const SizedBox(
                      width: 34,
                      height: 34,
                      child: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppSearchField(
                controller: _searchController,
                hintText: context.l10n.cashierSearchCategoryHint,
                onChanged: (String value) => _queryNotifier.value = value,
              ),
              const SizedBox(height: AppSpacing.sm),
              Flexible(
                child: ValueListenableBuilder<String>(
                  valueListenable: _queryNotifier,
                  builder: (BuildContext context, String rawQuery, _) {
                    final String q = rawQuery.trim().toLowerCase();
                    final List<Category> filtered = q.isEmpty
                        ? widget.categories
                        : widget.categories
                            .where(
                              (Category c) => c.name.toLowerCase().contains(q),
                            )
                            .toList(growable: false);

                    if (filtered.isEmpty && q.isNotEmpty) {
                      return AppEmptyState(
                        icon: Icons.label_outline_rounded,
                        message: context.l10n.categoriesNotFound,
                      );
                    }

                    return LayoutBuilder(
                      builder: (
                        BuildContext context,
                        BoxConstraints constraints,
                      ) {
                        final int cols = constraints.maxWidth >= 460 ? 3 : 2;
                        return CustomScrollView(
                          shrinkWrap: true,
                          slivers: <Widget>[
                            if (q.isEmpty)
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.xs,
                                  ),
                                  child: _NullCategoryTile(
                                    label: resetLabel,
                                    icon: widget.nullOptionIcon,
                                    selected: widget.selectedCategoryId == null,
                                    onTap: () => _select(null),
                                  ),
                                ),
                              ),
                            SliverGrid.builder(
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: cols,
                                crossAxisSpacing: 8,
                                mainAxisSpacing: 8,
                                mainAxisExtent: 56 * textScale,
                              ),
                              itemCount: filtered.length,
                              itemBuilder: (BuildContext context, int index) {
                                final Category category = filtered[index];
                                final bool isSelected =
                                    widget.selectedCategoryId == category.id;
                                return _CategoryGridTile(
                                  category: category,
                                  selected: isSelected,
                                  onTap: () => _select(category.id),
                                );
                              },
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NullCategoryTile extends StatelessWidget {
  const _NullCategoryTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primarySoft : AppColors.background,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.mdAll,
        side: BorderSide(
          color: selected ? AppColors.primary : Colors.transparent,
          width: 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: <Widget>[
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  icon,
                  size: 16,
                  color: selected ? Colors.white : AppColors.ink,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.subtitle.copyWith(
                    fontSize: 13.5,
                    color: selected ? AppColors.primary : AppColors.textPrimary,
                  ),
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryGridTile extends StatelessWidget {
  const _CategoryGridTile({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final Category category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String label = AppFormatters.capitalize(category.name);

    return Material(
      color: selected ? AppColors.primarySoft : AppColors.background,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.mdAll,
        side: BorderSide(
          color: selected ? AppColors.primary : Colors.transparent,
          width: 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: <Widget>[
              AppProductAvatar(
                name: label,
                seed: category.id,
                size: 30,
                borderRadius: 9,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.subtitle.copyWith(
                    fontSize: 12.5,
                    height: 1.2,
                    color: selected ? AppColors.primary : AppColors.textPrimary,
                  ),
                ),
              ),
              if (selected) ...<Widget>[
                const SizedBox(width: 4),
                const Icon(
                  Icons.check_circle_rounded,
                  size: 16,
                  color: AppColors.primary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
