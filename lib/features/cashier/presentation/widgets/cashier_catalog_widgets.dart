import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_product_avatar.dart';
import '../../../../core/widgets/app_search_field.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../categories/presentation/bloc/categories_bloc.dart';
import '../../../categories/presentation/widgets/category_picker_sheet.dart';
import '../../../products/domain/entities/product.dart';
import '../../domain/entities/cart_item.dart';
import '../bloc/cart_bloc.dart';
import '../bloc/catalog_bloc.dart';

class CashierTopHeader extends StatelessWidget {
  const CashierTopHeader({
    required this.searchController,
    required this.barcodeController,
    required this.barcodeFocusNode,
    required this.barcodeModeNotifier,
    required this.onToggleBarcodeMode,
    required this.onOpenCameraScanner,
    required this.onBarcodeSubmit,
    required this.onAddManualProduct,
    super.key,
  });

  final TextEditingController searchController;
  final TextEditingController barcodeController;
  final FocusNode barcodeFocusNode;
  final ValueNotifier<bool> barcodeModeNotifier;
  final VoidCallback onToggleBarcodeMode;
  final VoidCallback onOpenCameraScanner;
  final ValueChanged<String> onBarcodeSubmit;
  final VoidCallback onAddManualProduct;

  @override
  Widget build(BuildContext context) {
    final double hPad = context.screen.horizontalPadding;
    final double actionSize = context.r(44).clamp(40.0, 46.0);
    final double gap = context.w(AppSpacing.xs);

    return Container(
      color: AppColors.surface,
      padding: EdgeInsets.fromLTRB(
        hPad,
        AppSpacing.xs,
        hPad,
        AppSpacing.xxs,
      ),
      child: ValueListenableBuilder<bool>(
        valueListenable: barcodeModeNotifier,
        builder: (BuildContext context, bool isBarcodeMode, _) {
          return Row(
            children: <Widget>[
              Expanded(
                child: isBarcodeMode
                    ? AppSearchField(
                        controller: barcodeController,
                        focusNode: barcodeFocusNode,
                        prefixIcon: Icons.qr_code_scanner_rounded,
                        hintText: context.l10n.cashierScanBarcodeHint,
                        textInputAction: TextInputAction.done,
                        debounceDuration: Duration.zero,
                        onChanged: (_) {},
                        onSubmitted: onBarcodeSubmit,
                        trailingAction: _BarcodeModeToggleButton(
                          active: true,
                          onTap: onToggleBarcodeMode,
                        ),
                      )
                    : AppSearchField(
                        controller: searchController,
                        hintText: context.l10n.cashierSearchProductHint,
                        onChanged: (String value) => context
                            .read<CatalogBloc>()
                            .add(CatalogSearchChanged(value)),
                        trailingAction: _BarcodeModeToggleButton(
                          active: false,
                          onTap: onToggleBarcodeMode,
                        ),
                      ),
              ),
              SizedBox(width: gap),
              Tooltip(
                message: context.l10n.scannerCameraTooltip,
                child: Material(
                  color: AppColors.surfaceSecondary,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onOpenCameraScanner,
                    child: SizedBox(
                      width: actionSize,
                      height: actionSize,
                      child: Icon(
                        Icons.qr_code_scanner_rounded,
                        size: context.r(20).clamp(18.0, 22.0),
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: gap),
              Tooltip(
                message: context.l10n.cashierManualProduct,
                child: Material(
                  color: AppColors.primarySoft,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onAddManualProduct,
                    child: SizedBox(
                      width: actionSize,
                      height: actionSize,
                      child: Icon(
                        Icons.add_rounded,
                        size: context.r(22).clamp(20.0, 24.0),
                        color: AppColors.primaryHover,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BarcodeModeToggleButton extends StatelessWidget {
  const _BarcodeModeToggleButton({
    required this.active,
    required this.onTap,
  });

  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Tooltip(
        message: context.l10n.cashierScanBarcodeHint,
        child: Material(
          color: active ? AppColors.primary : Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 34,
              height: 34,
              child: Icon(
                active
                    ? Icons.search_rounded
                    : Icons.keyboard_alt_outlined,
                size: 18,
                color: active ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CategoryAndWholesaleBar extends StatefulWidget {
  const CategoryAndWholesaleBar({super.key});

  @override
  State<CategoryAndWholesaleBar> createState() =>
      _CategoryAndWholesaleBarState();
}

class _CategoryAndWholesaleBarState extends State<CategoryAndWholesaleBar> {
  final ScrollController _stripController = ScrollController();

  @override
  void dispose() {
    _stripController.dispose();
    super.dispose();
  }

  void _scrollStripToStart() {
    if (_stripController.hasClients && _stripController.offset > 0) {
      _stripController.jumpTo(0);
    }
  }

  Future<void> _openCategoryPicker(
    BuildContext context, {
    required List<Category> categories,
    required int? activeCategoryId,
  }) async {
    final CategoryPickerResult? result = await CategoryPickerSheet.show(
      context,
      categories: categories,
      selectedCategoryId: activeCategoryId,
    );
    if (result != null && context.mounted) {
      context
          .read<CatalogBloc>()
          .add(CatalogCategorySelected(result.categoryId));
      _scrollStripToStart();
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Category> categories =
        context.select((CategoriesBloc b) => b.state.categories);
    final int? activeCategoryId =
        context.select((CatalogBloc b) => b.state.activeCategoryId);
    final bool isWholesale =
        context.select((CartBloc b) => b.state.isWholesale);
    final double pillFontSize = context.sp(12.5);
    final double barHeight =
        (MediaQuery.textScalerOf(context).scale(pillFontSize * 1.45) + 28)
            .clamp(48.0, 84.0);

    // When a category is active, place it first in the strip (with ellipsis &
    // 1-tap clear) so long names or deep categories stay 100% visible on narrow
    // phones; otherwise keep "Semua" first.
    final List<Category?> orderedItems;
    if (activeCategoryId == null) {
      orderedItems = <Category?>[null, ...categories];
    } else {
      Category? active;
      final List<Category> rest = <Category>[];
      for (final Category c in categories) {
        if (c.id == activeCategoryId) {
          active = c;
        } else {
          rest.add(c);
        }
      }
      orderedItems = active == null
          ? <Category?>[null, ...categories]
          : <Category?>[active, null, ...rest];
    }

    return Container(
      height: barHeight,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.divider, width: 1)),
      ),
      child: Row(
        children: <Widget>[
          if (categories.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: AppSpacing.sm, right: 4),
              child: Tooltip(
                message: context.l10n.categoriesTitle,
                child: Material(
                  color: activeCategoryId != null
                      ? AppColors.primarySoft
                      : AppColors.surfaceSecondary,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => _openCategoryPicker(
                      context,
                      categories: categories,
                      activeCategoryId: activeCategoryId,
                    ),
                    child: SizedBox(
                      width: 32,
                      height: 32,
                      child: Icon(
                        Icons.grid_view_rounded,
                        size: 16,
                        color: activeCategoryId != null
                            ? AppColors.primary
                            : AppColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Expanded(
            child: ListView.separated(
              controller: _stripController,
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.fromLTRB(
                categories.isNotEmpty ? 2 : AppSpacing.md,
                6,
                AppSpacing.xs,
                6,
              ),
              itemCount: orderedItems.length,
              separatorBuilder: (_, _) => const SizedBox(width: 4),
              itemBuilder: (BuildContext context, int index) {
                final Category? category = orderedItems[index];
                if (category == null) {
                  return _CategoryPill(
                    label: context.l10n.commonAll,
                    selected: activeCategoryId == null,
                    onTap: () => context
                        .read<CatalogBloc>()
                        .add(const CatalogCategorySelected(null)),
                  );
                }
                final bool isSelected = activeCategoryId == category.id;
                return _CategoryPill(
                  label: AppFormatters.capitalize(category.name),
                  selected: isSelected,
                  onTap: () {
                    context
                        .read<CatalogBloc>()
                        .add(CatalogCategorySelected(category.id));
                    _scrollStripToStart();
                  },
                  onClear: isSelected
                      ? () => context
                          .read<CatalogBloc>()
                          .add(const CatalogCategorySelected(null))
                      : null,
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md, left: 6),
            child: _WholesaleTogglePill(
              isWholesale: isWholesale,
              onToggle: () {
                unawaited(HapticFeedback.selectionClick());
                context
                    .read<CartBloc>()
                    .add(CartWholesaleToggled(!isWholesale));
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.onClear,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.ink : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        onTap: onTap,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                context.w(11),
                6,
                onClear != null ? context.w(8) : context.w(11),
                6,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: context.w(selected ? 140 : 172),
                    ),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: context.sp(12.5),
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                        color: selected ? Colors.white : AppColors.textSecondary,
                      ),
                    ),
                  ),
              if (onClear != null) ...<Widget>[
                const SizedBox(width: 4),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onClear,
                  child: const Icon(
                    Icons.close_rounded,
                    size: 14,
                    color: Colors.white70,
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

class _WholesaleTogglePill extends StatelessWidget {
  const _WholesaleTogglePill({
    required this.isWholesale,
    required this.onToggle,
  });

  final bool isWholesale;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isWholesale ? AppColors.primarySoft : AppColors.surfaceSecondary,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        onTap: onToggle,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (isWholesale) ...<Widget>[
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 5),
              ],
              Text(
                context.l10n.cashierWholesale,
                maxLines: 1,
                style: TextStyle(
                  fontSize: context.sp(11.5),
                  fontWeight: FontWeight.w700,
                  color: isWholesale
                      ? AppColors.primaryHover
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProductCatalogGrid extends StatelessWidget {
  const ProductCatalogGrid({
    required this.scrollController,
    super.key,
  });

  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    final bool isWholesale =
        context.select((CartBloc b) => b.state.isWholesale);

    return RepaintBoundary(
      child: BlocBuilder<CatalogBloc, CatalogState>(
        buildWhen: (CatalogState prev, CatalogState curr) =>
            prev.products != curr.products ||
            prev.isLoading != curr.isLoading ||
            prev.isLoadingMore != curr.isLoadingMore,
        builder: (BuildContext context, CatalogState state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.products.isEmpty) {
            return AppEmptyState(
              icon: Icons.inventory_2_outlined,
              message: context.l10n.productsEmpty,
            );
          }

          return LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final int columns =
                  (constraints.maxWidth / context.screen.gridMinTileWidth)
                      .floor()
                      .clamp(2, 5);
              final double hPad = context.screen.horizontalPadding;
              final double gridGap = context.w(10).clamp(8.0, 12.0);
              final double avatarSize = context.r(38).clamp(32.0, 42.0);
              final double cardPad = context.w(AppSpacing.sm).clamp(9.0, 14.0);
              final TextScaler scaler = MediaQuery.textScalerOf(context);
              final double nameLineH =
                  scaler.scale(context.sp(13)) * 1.32;
              final double priceLineH =
                  scaler.scale(context.sp(14.5)) * 1.32;
              // Exact vertical budget with OEM font-metric breathing room so
              // 2-line product names + prices never overflow on any compact phone.
              final double cardExtent = (cardPad * 2) +
                  avatarSize +
                  14 +
                  (nameLineH * 2) +
                  4 +
                  priceLineH +
                  8;

              return NotificationListener<OverscrollNotification>(
                onNotification: (OverscrollNotification notification) {
                  if (notification.overscroll > 0) {
                    final CatalogBloc bloc = context.read<CatalogBloc>();
                    if (bloc.state.canLoadMore) {
                      bloc.add(const CatalogLoadMoreRequested());
                    }
                  }
                  return false;
                },
                child: CustomScrollView(
                  controller: scrollController,
                  slivers: <Widget>[
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        hPad,
                        AppSpacing.sm,
                        hPad,
                        state.isLoadingMore ? AppSpacing.xs : AppSpacing.md,
                      ),
                      sliver: SliverGrid.builder(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          crossAxisSpacing: gridGap,
                          mainAxisSpacing: gridGap,
                          mainAxisExtent: cardExtent,
                        ),
                        itemCount: state.products.length,
                        itemBuilder: (BuildContext context, int index) {
                          final Product product = state.products[index];
                          return _ProductGridCard(
                            product: product,
                            isWholesale: isWholesale,
                          );
                        },
                      ),
                    ),
                    if (state.isLoadingMore)
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.only(
                            top: AppSpacing.xs,
                            bottom: AppSpacing.md,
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
              );
            },
          );
        },
      ),
    );
  }
}

class _ProductGridCard extends StatelessWidget {
  const _ProductGridCard({
    required this.product,
    required this.isWholesale,
  });

  final Product product;
  final bool isWholesale;

  @override
  Widget build(BuildContext context) {
    final bool outOfStock = product.isOutOfStock;
    final int displayPrice = product.effectivePrice(isWholesale: isWholesale);
    final int inCartQty = context.select<CartBloc, int>((CartBloc bloc) {
      final String targetId = product.id.toString();
      int totalQty = 0;
      for (final CartItem item in bloc.state.items) {
        if (!item.isCustom && item.productId == targetId) {
          totalQty += item.qty;
        }
      }
      return totalQty;
    });
    final bool inCart = inCartQty > 0;

    return Opacity(
      opacity: outOfStock ? 0.48 : 1.0,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: inCart ? AppColors.primary : Colors.transparent,
            width: inCart ? 2 : 0,
          ),
          boxShadow: AppShadows.tile,
        ),
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () {
                    unawaited(HapticFeedback.lightImpact());
                    context.read<CartBloc>().add(CartProductAdded(product));
                  },
                  child: Padding(
                    padding: EdgeInsets.all(
                      context.w(AppSpacing.sm).clamp(9.0, 14.0),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            AppProductAvatar(
                              name: product.name,
                              seed: product.categoryId ?? product.id,
                              size: context.r(38).clamp(32.0, 42.0),
                              borderRadius: context.r(11).clamp(9.0, 12.0),
                            ),
                            if (!inCart && product.trackStock)
                              Flexible(
                                child: Padding(
                                  padding:
                                      const EdgeInsets.only(left: 6, top: 2),
                                  child: Text(
                                    outOfStock
                                        ? context.l10n.productsOutOfStock
                                        : '${product.stock}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        AppTypography.tabularDigits.copyWith(
                                      fontSize: context.sp(11.5),
                                      fontWeight: FontWeight.w600,
                                      color: outOfStock
                                          ? AppColors.danger
                                          : (product.isLowStock
                                              ? AppColors.warning
                                              : AppColors.textTertiary),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              product.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodyMedium.copyWith(
                                fontSize: context.sp(13),
                                fontWeight: FontWeight.w600,
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                AppFormatters.currency(displayPrice),
                                maxLines: 1,
                                style: AppTypography.price.copyWith(
                                  fontSize: context.sp(14.5),
                                  color: inCart
                                      ? AppColors.primaryHover
                                      : AppColors.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (inCart)
              Positioned(
                top: 0,
                right: 0,
                child: _ProductQuickDecrementPill(
                  qty: inCartQty,
                  tooltip: inCartQty == 1
                      ? context.l10n.commonDelete
                      : context.l10n.cashierDecreaseQty,
                  onTap: () {
                    unawaited(HapticFeedback.selectionClick());
                    context
                        .read<CartBloc>()
                        .add(CartProductDecremented(product));
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProductQuickDecrementPill extends StatelessWidget {
  const _ProductQuickDecrementPill({
    required this.qty,
    required this.tooltip,
    required this.onTap,
  });

  final int qty;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool isDelete = qty == 1;
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Material(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: 28,
                    minWidth: 46,
                  ),
                  child: Padding(
                    padding: isDelete
                        ? const EdgeInsets.fromLTRB(3, 3, 9, 3)
                        : const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (isDelete) ...<Widget>[
                          Container(
                            width: 22,
                            height: 22,
                            decoration: const BoxDecoration(
                              color: AppColors.surface,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.delete_outline_rounded,
                              size: 14,
                              color: AppColors.danger,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ] else ...<Widget>[
                          const Icon(
                            Icons.remove_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                          Container(
                            width: 1,
                            height: 11,
                            margin: const EdgeInsets.symmetric(horizontal: 5),
                            color: Colors.white.withValues(alpha: 0.30),
                          ),
                        ],
                        Text(
                          '$qty',
                          maxLines: 1,
                          style: AppTypography.tabularDigits.copyWith(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Floating stark ink cart bar anchored above phone tabs.
class FloatingPhoneCartBar extends StatelessWidget {
  const FloatingPhoneCartBar({
    required this.onOpenCart,
    super.key,
  });

  final VoidCallback onOpenCart;

  @override
  Widget build(BuildContext context) {
    final ({int itemCount, int totalUnits, int total, int heldCount}) cart =
        context.select(
      (CartBloc b) => (
        itemCount: b.state.itemCount,
        totalUnits: b.state.totalUnits,
        total: b.state.total,
        heldCount: b.state.heldCarts.length,
      ),
    );

    if (cart.itemCount == 0 && cart.heldCount == 0) {
      return const SizedBox.shrink();
    }

    final bool isHeldOnly = cart.itemCount == 0 && cart.heldCount > 0;

    final double hPad = context.screen.horizontalPadding;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        hPad,
        AppSpacing.xxs,
        hPad,
        AppSpacing.sm,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          boxShadow: AppShadows.floating,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              unawaited(HapticFeedback.lightImpact());
              onOpenCart();
            },
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.w(14),
                vertical: context.h(13).clamp(10.0, 14.0),
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    constraints: const BoxConstraints(
                      minWidth: 30,
                      minHeight: 30,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isHeldOnly ? AppColors.warning : AppColors.primary,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: isHeldOnly
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const Icon(
                                Icons.pause_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                '${cart.heldCount}',
                                style: AppTypography.tabularDigits.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            '${cart.totalUnits}',
                            style: AppTypography.tabularDigits.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                  ),
                  SizedBox(width: context.w(10).clamp(8.0, 12.0)),
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          isHeldOnly
                              ? context.l10n.cashierHeldCartsTitle
                              : cart.heldCount > 0
                                  ? '${context.l10n.cashierCartItemCount(cart.itemCount)} · ${cart.heldCount} ${context.l10n.cashierHeldCartsTitle.toLowerCase()}'
                                  : context.l10n
                                      .cashierCartItemCount(cart.itemCount),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: context.sp(isHeldOnly ? 14 : 11),
                            fontWeight:
                                isHeldOnly ? FontWeight.w700 : FontWeight.w500,
                            color: isHeldOnly
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.72),
                          ),
                        ),
                        if (isHeldOnly)
                          Text(
                            context.l10n.cashierResumeHeldHint,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: context.sp(11.5),
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.68),
                            ),
                          )
                        else
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              AppFormatters.currency(cart.total),
                              maxLines: 1,
                              style: AppTypography.tabularDigits.copyWith(
                                fontSize: context.sp(16.5),
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(width: context.w(AppSpacing.xs).clamp(6.0, 12.0)),
                  Flexible(
                    flex: 4,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        isHeldOnly
                            ? context.l10n.cashierOpen
                            : context.l10n.cashierViewCart,
                        maxLines: 1,
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontSize: context.sp(13.5),
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
