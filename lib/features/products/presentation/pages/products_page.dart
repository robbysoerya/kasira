import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/export/pos_csv_exporter.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_product_avatar.dart';
import '../../../../core/widgets/app_quantity_stepper.dart';
import '../../../../core/widgets/app_search_field.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../categories/presentation/bloc/categories_bloc.dart';
import '../../../categories/presentation/pages/categories_page.dart';
import '../../../lan_sync/presentation/widgets/lan_sync_status_widgets.dart';
import '../../domain/entities/product.dart';
import '../bloc/products_bloc.dart';
import '../mixins/products_page_mixin.dart';

/// Product catalog management screen with inline stock adjustment and compact
/// Products / Categories segmented switcher.
///
/// Controllers & CRUD actions live in [ProductsPageMixin] (zero `setState`).
class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key, this.onShareCsv});

  final CsvShareCallback? onShareCsv;

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> with ProductsPageMixin {
  @override
  Widget build(BuildContext context) {
    final bool isCompact = context.isCompact;
    final bool isReadOnly = LanSyncReader.watchIsClientReadOnly(context);

    return MultiBlocListener(
      listeners: <BlocListener<dynamic, dynamic>>[
        BlocListener<ProductsBloc, ProductsState>(
          listenWhen: (ProductsState prev, ProductsState curr) =>
              prev.searchQuery != curr.searchQuery ||
              prev.stockFilter != curr.stockFilter,
          listener: (_, _) => resetScroll(),
        ),
        BlocListener<ProductsBloc, ProductsState>(
          listenWhen: (ProductsState prev, ProductsState curr) =>
              prev.feedbackNonce != curr.feedbackNonce,
          listener: handleProductsFeedback,
        ),
      ],
      child: ValueListenableBuilder<int>(
        valueListenable: compactTabNotifier,
        builder: (BuildContext context, int activeCompactTab, _) {
          final bool showCategories = isCompact && activeCompactTab == 1;

          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(
              backgroundColor: AppColors.surface,
              surfaceTintColor: Colors.transparent,
              title: Text(
                showCategories
                    ? context.l10n.categoriesTitle
                    : context.l10n.productsTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.headline,
              ),
              actions: <Widget>[
                if (!showCategories) ...<Widget>[
                  ValueListenableBuilder<bool>(
                    valueListenable: isExportingCsvNotifier,
                    builder: (BuildContext btnCtx, bool isExporting, _) {
                      return IconButton(
                        tooltip: context.l10n.exportInventoryCsvTooltip,
                        onPressed: isExporting
                            ? null
                            : () => exportInventoryCsv(btnCtx),
                        icon: isExporting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
                                Icons.file_download_outlined,
                                color: AppColors.ink,
                              ),
                      );
                    },
                  ),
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
                        onPressed: openAddProduct,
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
              ],
            ),
            body: Column(
              children: <Widget>[
                if (isCompact)
                  Container(
                    width: double.infinity,
                    color: AppColors.surface,
                    padding: EdgeInsets.fromLTRB(
                      context.screen.horizontalPadding,
                      AppSpacing.xxs,
                      context.screen.horizontalPadding,
                      showCategories ? AppSpacing.sm : AppSpacing.xs,
                    ),
                    child: AppSegmentedPill<int>(
                      items: <(int, String)>[
                        (0, context.l10n.navProducts),
                        (1, context.l10n.navCategories),
                      ],
                      selected: activeCompactTab,
                      onChanged: (int value) =>
                          compactTabNotifier.value = value,
                    ),
                  ),
                if (showCategories)
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.divider,
                  ),
                if (isReadOnly && !showCategories)
                  const LanSyncReadOnlyBanner(),
                Expanded(
                  child: showCategories
                      ? const CategoriesPage(embedded: true)
                      : _ProductsBody(
                          searchController: searchController,
                          scrollController: scrollController,
                          isReadOnly: isReadOnly,
                          onAdd: openAddProduct,
                          onEdit: openEditProduct,
                          onDuplicate: openDuplicateProduct,
                          onDelete: confirmDeleteProduct,
                          onRestock: openStockAdjustSheet,
                          onViewStockHistory: openStockHistorySheet,
                          onSelectStockFilter: selectStockFilter,
                          onResetFilters: resetFilters,
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ProductsBody extends StatelessWidget {
  const _ProductsBody({
    required this.searchController,
    required this.scrollController,
    required this.isReadOnly,
    required this.onAdd,
    required this.onEdit,
    required this.onDuplicate,
    required this.onDelete,
    required this.onRestock,
    required this.onViewStockHistory,
    required this.onSelectStockFilter,
    required this.onResetFilters,
  });

  final TextEditingController searchController;
  final ScrollController scrollController;
  final bool isReadOnly;
  final VoidCallback onAdd;
  final ValueChanged<Product> onEdit;
  final ValueChanged<Product> onDuplicate;
  final ValueChanged<Product> onDelete;
  final ValueChanged<Product> onRestock;
  final ValueChanged<Product> onViewStockHistory;
  final ValueChanged<ProductStockFilter> onSelectStockFilter;
  final VoidCallback onResetFilters;

  @override
  Widget build(BuildContext context) {
    final Map<int, String> categoryMap = context.select(
      (CategoriesBloc bloc) => <int, String>{
        for (final Category c in bloc.state.categories)
          c.id: AppFormatters.capitalize(c.name),
      },
    );

    return Column(
      children: <Widget>[
        Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(
              bottom: BorderSide(color: AppColors.divider),
            ),
          ),
          padding: EdgeInsets.fromLTRB(
            context.screen.horizontalPadding,
            AppSpacing.xs,
            context.screen.horizontalPadding,
            AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              AppSearchField(
                controller: searchController,
                hintText: context.l10n.cashierSearchProductHint,
                onChanged: (String value) => context
                    .read<ProductsBloc>()
                    .add(ProductsSearchChanged(value)),
              ),
              const SizedBox(height: AppSpacing.xs),
              BlocSelector<
                  ProductsBloc,
                  ProductsState,
                  ({
                    ProductStockFilter filter,
                    int lowCount,
                    int outCount,
                  })>(
                selector: (ProductsState s) => (
                  filter: s.stockFilter,
                  lowCount: s.lowStockCount,
                  outCount: s.outOfStockCount,
                ),
                builder: (
                  BuildContext context,
                  ({
                    ProductStockFilter filter,
                    int lowCount,
                    int outCount,
                  }) stockMeta,
                ) {
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        _StockFilterChip(
                          label: context.l10n.productsFilterAll,
                          selected: stockMeta.filter == ProductStockFilter.all,
                          onTap: () =>
                              onSelectStockFilter(ProductStockFilter.all),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        _StockFilterChip(
                          label: context.l10n.productsFilterLowStock,
                          count: stockMeta.lowCount,
                          accentColor: AppColors.warning,
                          accentSoftColor: AppColors.warningSoft,
                          selected:
                              stockMeta.filter == ProductStockFilter.lowStock,
                          onTap: () =>
                              onSelectStockFilter(ProductStockFilter.lowStock),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        _StockFilterChip(
                          label: context.l10n.productsFilterOutOfStock,
                          count: stockMeta.outCount,
                          accentColor: AppColors.danger,
                          accentSoftColor: AppColors.dangerSoft,
                          selected:
                              stockMeta.filter == ProductStockFilter.outOfStock,
                          onTap: () => onSelectStockFilter(
                            ProductStockFilter.outOfStock,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: BlocBuilder<ProductsBloc, ProductsState>(
            buildWhen: (ProductsState prev, ProductsState curr) =>
                prev.products != curr.products ||
                prev.isLoading != curr.isLoading ||
                prev.isLoadingMore != curr.isLoadingMore ||
                prev.searchQuery != curr.searchQuery ||
                prev.stockFilter != curr.stockFilter,
            builder: (BuildContext context, ProductsState state) {
              if (state.isLoading) {
                return const Center(child: CircularProgressIndicator());
              }
              if (state.products.isEmpty) {
                final bool hasActiveFilter = state.searchQuery.isNotEmpty ||
                    state.stockFilter != ProductStockFilter.all;
                return AppEmptyState(
                  icon: Icons.inventory_2_outlined,
                  message: state.searchQuery.isNotEmpty
                      ? context.l10n.productsNotFound
                      : (state.stockFilter != ProductStockFilter.all
                          ? context.l10n.productsFilterEmpty
                          : context.l10n.productsEmpty),
                  action: hasActiveFilter
                      ? OutlinedButton(
                          onPressed: onResetFilters,
                          child: Text(context.l10n.productsResetFilter),
                        )
                      : (isReadOnly
                          ? null
                          : FilledButton.icon(
                              onPressed: onAdd,
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: Text(context.l10n.productsAddFirst),
                            )),
                );
              }

              final int count = state.products.length;
              return RepaintBoundary(
                child: NotificationListener<OverscrollNotification>(
                  onNotification: (OverscrollNotification notification) {
                    if (notification.overscroll > 0) {
                      final ProductsBloc bloc = context.read<ProductsBloc>();
                      if (bloc.state.canLoadMore) {
                        bloc.add(const ProductsLoadMoreRequested());
                      }
                    }
                    return false;
                  },
                  child: CustomScrollView(
                    controller: scrollController,
                    slivers: <Widget>[
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.md,
                          AppSpacing.md,
                          state.isLoadingMore ? AppSpacing.sm : AppSpacing.xl,
                        ),
                        sliver: SliverList.separated(
                          itemCount: count,
                          separatorBuilder: (_, _) => const ColoredBox(
                            color: AppColors.surface,
                            child: Divider(
                              height: 1,
                              thickness: 1,
                              indent: 70,
                              color: AppColors.divider,
                            ),
                          ),
                          itemBuilder: (BuildContext context, int index) {
                            final Product product = state.products[index];
                            final bool isFirst = index == 0;
                            final bool isLast = index == count - 1;
                            return _ProductListRow(
                              product: product,
                              categoryLabel: categoryMap[product.categoryId],
                              isFirst: isFirst,
                              isLast: isLast,
                              isReadOnly: isReadOnly,
                              onAdjustStock: (int delta) => context
                                  .read<ProductsBloc>()
                                  .add(
                                    ProductStockAdjusted(
                                      productId: product.id,
                                      delta: delta,
                                    ),
                                  ),
                              onRestock: () => onRestock(product),
                              onViewStockHistory: () =>
                                  onViewStockHistory(product),
                              onDuplicate: () => onDuplicate(product),
                              onEdit: () => onEdit(product),
                              onDelete: () => onDelete(product),
                            );
                          },
                        ),
                      ),
                      if (state.isLoadingMore)
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.only(
                              top: AppSpacing.xs,
                              bottom: AppSpacing.xl,
                            ),
                            child: Center(
                              child: SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

enum _ProductMenuAction { restock, stockHistory, edit, duplicate, delete }

class _StockFilterChip extends StatelessWidget {
  const _StockFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.count = 0,
    this.accentColor = AppColors.ink,
    this.accentSoftColor = AppColors.surfaceSecondary,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int count;
  final Color accentColor;
  final Color accentSoftColor;

  @override
  Widget build(BuildContext context) {
    final Color bgColor = selected
        ? (accentColor == AppColors.ink ? AppColors.ink : accentColor)
        : (count > 0 ? accentSoftColor : AppColors.surfaceSecondary);
    final Color fgColor = selected
        ? Colors.white
        : (count > 0 ? accentColor : AppColors.textSecondary);

    return Material(
      color: bgColor,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                label,
                style: AppTypography.label.copyWith(
                  color: fgColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (count > 0) ...<Widget>[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.22)
                        : accentColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    '$count',
                    style: AppTypography.label.copyWith(
                      fontSize: 11,
                      color: selected ? Colors.white : accentColor,
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTypography.tabularFeatures,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductListRow extends StatelessWidget {
  const _ProductListRow({
    required this.product,
    required this.categoryLabel,
    required this.isFirst,
    required this.isLast,
    required this.isReadOnly,
    required this.onAdjustStock,
    required this.onRestock,
    required this.onViewStockHistory,
    required this.onDuplicate,
    required this.onEdit,
    required this.onDelete,
  });

  final Product product;
  final String? categoryLabel;
  final bool isFirst;
  final bool isLast;
  final bool isReadOnly;
  final ValueChanged<int> onAdjustStock;
  final VoidCallback onRestock;
  final VoidCallback onViewStockHistory;
  final VoidCallback onDuplicate;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final bool hasWholesale = product.wholesalePrice != product.price;
    final BorderRadius radius = BorderRadius.vertical(
      top: isFirst ? const Radius.circular(AppRadius.lg) : Radius.zero,
      bottom: isLast ? const Radius.circular(AppRadius.lg) : Radius.zero,
    );

    final List<String> metaParts = <String>[
      ?categoryLabel,
      ?product.barcode,
      if (!product.trackStock) context.l10n.productsNoStock,
    ];

    final Widget productInfo = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          product.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.subtitle,
        ),
        if (metaParts.isNotEmpty ||
            (product.trackStock &&
                (product.isOutOfStock || product.isLowStock))) ...<Widget>[
          const SizedBox(height: 3),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              if (metaParts.isNotEmpty)
                Text(
                  metaParts.join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.label.copyWith(
                    fontWeight: FontWeight.w400,
                  ),
                ),
              if (product.trackStock && product.isOutOfStock)
                AppStatusBadge(
                  label: context.l10n.productsOutOfStock,
                  tone: AppBadgeTone.danger,
                  showDot: true,
                  compact: true,
                )
              else if (product.trackStock && product.isLowStock)
                AppStatusBadge(
                  label: context.l10n.productsLowStock,
                  tone: AppBadgeTone.warning,
                  showDot: true,
                  compact: true,
                ),
            ],
          ),
        ],
        const SizedBox(height: 5),
        Wrap(
          spacing: 8,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(
              AppFormatters.currency(product.price),
              style: AppTypography.price,
            ),
            if (hasWholesale)
              Text(
                '${context.l10n.cashierWholesale} ${AppFormatters.currency(product.wholesalePrice)}',
                style: AppTypography.label.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontFeatures: AppTypography.tabularFeatures,
                ),
              ),
          ],
        ),
      ],
    );

    final Widget stockControls = AppQuantityStepper(
      compact: true,
      value: product.stock,
      valueColor: product.isOutOfStock
          ? AppColors.danger
          : (product.isLowStock ? AppColors.warning : AppColors.textPrimary),
      onDecrement: () => onAdjustStock(-1),
      onIncrement: () => onAdjustStock(1),
    );

    final Widget menuButton = PopupMenuButton<_ProductMenuAction>(
      padding: EdgeInsets.zero,
      icon: const Icon(
        Icons.more_horiz_rounded,
        size: 20,
        color: AppColors.textSecondary,
      ),
      onSelected: (_ProductMenuAction action) {
        switch (action) {
          case _ProductMenuAction.restock:
            onRestock();
          case _ProductMenuAction.stockHistory:
            onViewStockHistory();
          case _ProductMenuAction.edit:
            onEdit();
          case _ProductMenuAction.duplicate:
            onDuplicate();
          case _ProductMenuAction.delete:
            onDelete();
        }
      },
      itemBuilder: (BuildContext context) =>
          <PopupMenuEntry<_ProductMenuAction>>[
        if (product.trackStock) ...<PopupMenuEntry<_ProductMenuAction>>[
          PopupMenuItem<_ProductMenuAction>(
            value: _ProductMenuAction.restock,
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.tune_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 10),
                Text(context.l10n.productsRestockAction),
              ],
            ),
          ),
          PopupMenuItem<_ProductMenuAction>(
            value: _ProductMenuAction.stockHistory,
            child: Row(
              children: <Widget>[
                const Icon(Icons.history_rounded, size: 18),
                const SizedBox(width: 10),
                Text(context.l10n.productsStockHistoryAction),
              ],
            ),
          ),
          const PopupMenuDivider(),
        ],
        PopupMenuItem<_ProductMenuAction>(
          value: _ProductMenuAction.edit,
          child: Row(
            children: <Widget>[
              const Icon(Icons.edit_outlined, size: 18),
              const SizedBox(width: 10),
              Text(context.l10n.commonEdit),
            ],
          ),
        ),
        PopupMenuItem<_ProductMenuAction>(
          value: _ProductMenuAction.duplicate,
          child: Row(
            children: <Widget>[
              const Icon(Icons.content_copy_outlined, size: 18),
              const SizedBox(width: 10),
              Text(context.l10n.commonDuplicate),
            ],
          ),
        ),
        PopupMenuItem<_ProductMenuAction>(
          value: _ProductMenuAction.delete,
          child: Row(
            children: <Widget>[
              const Icon(
                Icons.delete_outline_rounded,
                size: 18,
                color: AppColors.danger,
              ),
              const SizedBox(width: 10),
              Text(
                context.l10n.commonDelete,
                style: const TextStyle(color: AppColors.danger),
              ),
            ],
          ),
        ),
      ],
    );

    return Material(
      color: AppColors.surface,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isReadOnly ? null : onEdit,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 14,
          ),
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool isWide = constraints.maxWidth >= 500;
              if (isWide) {
                return Row(
                  children: <Widget>[
                    AppProductAvatar(
                      name: product.name,
                      seed: product.categoryId ?? product.id,
                      size: 42,
                      borderRadius: 12,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: productInfo),
                    const SizedBox(width: AppSpacing.sm),
                    if (product.trackStock && !isReadOnly) ...<Widget>[
                      stockControls,
                      const SizedBox(width: AppSpacing.xs),
                    ] else if (product.trackStock && isReadOnly) ...<Widget>[
                      Text(
                        context.l10n.productsStockBadge(product.stock),
                        style: AppTypography.label.copyWith(
                          fontFeatures: AppTypography.tabularFeatures,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    if (!isReadOnly) menuButton,
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      AppProductAvatar(
                        name: product.name,
                        seed: product.categoryId ?? product.id,
                        size: 42,
                        borderRadius: 12,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(child: productInfo),
                      if (!isReadOnly) menuButton,
                    ],
                  ),
                  if (product.trackStock && !isReadOnly) ...<Widget>[
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.only(left: 54),
                      child: Row(
                        children: <Widget>[
                          stockControls,
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: Material(
                                color: AppColors.surfaceSecondary,
                                shape: const StadiumBorder(),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: onRestock,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        const Icon(
                                          Icons.tune_rounded,
                                          size: 13,
                                          color: AppColors.primary,
                                        ),
                                        const SizedBox(width: 4),
                                        Flexible(
                                          child: Text(
                                            context.l10n.productsStockBadge(
                                              product.stock,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTypography.label.copyWith(
                                              fontFeatures:
                                                  AppTypography.tabularFeatures,
                                              fontWeight: FontWeight.w600,
                                              color: product.isOutOfStock
                                                  ? AppColors.danger
                                                  : (product.isLowStock
                                                      ? AppColors.warning
                                                      : AppColors.textPrimary),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else if (product.trackStock && isReadOnly) ...<Widget>[
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.only(left: 54),
                      child: Text(
                        context.l10n.productsStockBadge(product.stock),
                        style: AppTypography.label.copyWith(
                          fontFeatures: AppTypography.tabularFeatures,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
