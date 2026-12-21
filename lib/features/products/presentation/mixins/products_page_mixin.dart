import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/failure_l10n.dart';
import '../../../../core/export/pos_csv_exporter.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/sharing/pos_share_helper.dart';
import '../../../../core/widgets/app_confirm_dialog.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../categories/presentation/bloc/categories_bloc.dart';
import '../../domain/entities/product.dart';
import '../bloc/products_bloc.dart';
import '../pages/products_page.dart';
import '../widgets/product_form_dialog.dart';
import '../widgets/stock_sheets.dart';

/// Controllers, scroll pagination, CRUD dialogs, and feedback handlers for
/// [ProductsPage] (zero `setState` calls).
mixin ProductsPageMixin on State<ProductsPage> {
  @protected
  final TextEditingController searchController = TextEditingController();
  @protected
  final ScrollController scrollController = ScrollController();
  @protected
  final ValueNotifier<int> compactTabNotifier = ValueNotifier<int>(0);
  @protected
  final ValueNotifier<bool> isExportingCsvNotifier = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    scrollController
      ..removeListener(_onScroll)
      ..dispose();
    searchController.dispose();
    compactTabNotifier.dispose();
    isExportingCsvNotifier.dispose();
    super.dispose();
  }

  @protected
  void resetScroll() {
    if (scrollController.hasClients && scrollController.offset > 0) {
      scrollController.jumpTo(0);
    }
  }

  void _onScroll() {
    if (!scrollController.hasClients) return;
    final ProductsBloc bloc = context.read<ProductsBloc>();
    if (!bloc.state.canLoadMore) return;
    final double threshold = scrollController.position.maxScrollExtent - 240;
    if (scrollController.position.pixels >= threshold) {
      bloc.add(const ProductsLoadMoreRequested());
    }
  }

  @protected
  void handleProductsFeedback(BuildContext context, ProductsState state) {
    switch (state.feedbackType) {
      case ProductsFeedbackType.added:
        AppToast.show(
          context,
          context.l10n.productsSaved,
          type: ToastType.success,
        );
      case ProductsFeedbackType.updated:
        AppToast.show(
          context,
          context.l10n.productsUpdated,
          type: ToastType.success,
        );
      case ProductsFeedbackType.deleted:
        AppToast.show(
          context,
          context.l10n.productsDeleted,
          type: ToastType.success,
        );
      case ProductsFeedbackType.stockAdjusted:
        AppToast.show(
          context,
          context.l10n.productsStockAdjustedSuccess,
          type: ToastType.success,
        );
      case ProductsFeedbackType.error:
        final failure = state.failure;
        if (failure != null) {
          AppToast.show(
            context,
            failure.toLocalizedMessage(context.l10n),
            type: ToastType.error,
          );
        }
      case ProductsFeedbackType.none:
        break;
    }
  }

  @protected
  Future<void> openAddProduct() async {
    final List<Category> categories =
        context.read<CategoriesBloc>().state.categories;
    final ProductInput? input = await ProductFormDialog.show(
      context,
      categories: categories,
      title: context.l10n.productsAddTitle,
    );
    if (input != null && mounted) {
      context.read<ProductsBloc>().add(ProductCreated(input));
    }
  }

  @protected
  Future<void> openEditProduct(Product product) async {
    final List<Category> categories =
        context.read<CategoriesBloc>().state.categories;
    final ProductInput? input = await ProductFormDialog.show(
      context,
      categories: categories,
      title: context.l10n.productsEditTitle,
      initialProduct: product,
    );
    if (input != null && mounted) {
      context
          .read<ProductsBloc>()
          .add(ProductUpdated(id: product.id, input: input));
    }
  }

  @protected
  Future<void> openDuplicateProduct(Product product) async {
    final List<Category> categories =
        context.read<CategoriesBloc>().state.categories;
    final ProductInput? input = await ProductFormDialog.show(
      context,
      categories: categories,
      title: context.l10n.productsDuplicateTitle,
      initialProduct: product,
      clearBarcodeOnInit: true,
    );
    if (input != null && mounted) {
      context.read<ProductsBloc>().add(ProductCreated(input));
    }
  }

  @protected
  Future<void> confirmDeleteProduct(Product product) async {
    final bool confirmed = await AppConfirmDialog.show(
      context,
      title: context.l10n.productsDeleteTitle,
      message:
          '${context.l10n.productsDeleteConfirm(product.name)}\n${context.l10n.commonActionCannotBeUndone}',
      confirmLabel: context.l10n.commonConfirmDelete,
      isDestructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (confirmed && mounted) {
      context.read<ProductsBloc>().add(ProductDeleted(product.id));
    }
  }

  @protected
  void selectStockFilter(ProductStockFilter filter) {
    unawaited(HapticFeedback.selectionClick());
    context.read<ProductsBloc>().add(ProductsStockFilterChanged(filter));
  }

  @protected
  void resetFilters() {
    unawaited(HapticFeedback.selectionClick());
    if (searchController.text.isNotEmpty) {
      searchController.clear();
      context.read<ProductsBloc>().add(const ProductsSearchChanged(''));
    }
    if (context.read<ProductsBloc>().state.stockFilter !=
        ProductStockFilter.all) {
      context
          .read<ProductsBloc>()
          .add(const ProductsStockFilterChanged(ProductStockFilter.all));
    }
  }

  @protected
  Future<void> openStockAdjustSheet(Product product) async {
    final StockAdjustmentInput? input = await StockAdjustSheet.show(
      context,
      product: product,
    );
    if (input != null && mounted) {
      context.read<ProductsBloc>().add(
            ProductStockOpnameSubmitted(
              productId: product.id,
              mode: input.mode,
              quantity: input.quantity,
              note: input.note,
            ),
          );
    }
  }

  @protected
  Future<void> openStockHistorySheet(Product product) async {
    final ProductsBloc bloc = context.read<ProductsBloc>();
    await StockMovementHistorySheet.show(
      context,
      product: product,
      loadMovements: () => bloc.fetchStockMovements(product.id),
      onRequestAdjust: () => unawaited(openStockAdjustSheet(product)),
    );
  }

  @protected
  Future<void> exportInventoryCsv(BuildContext buttonContext) async {
    if (isExportingCsvNotifier.value) return;
    isExportingCsvNotifier.value = true;
    unawaited(HapticFeedback.lightImpact());

    try {
      final Rect? origin = PosShareHelper.shareOriginFromContext(buttonContext);
      final ProductsBloc productsBloc = context.read<ProductsBloc>();
      final List<Category> categories =
          context.read<CategoriesBloc>().state.categories;
      final List<Product> products = await productsBloc.fetchProductsForExport();
      if (!mounted) return;

      if (products.isEmpty) {
        AppToast.show(context, context.l10n.exportCsvEmpty);
        return;
      }

      final Map<int, String> categoryMap = <int, String>{
        for (final Category c in categories)
          c.id: AppFormatters.capitalize(c.name),
      };
      final String csv = await PosCsvExporter.buildInventoryCsvInIsolate(
        products: products,
        categoryNames: categoryMap,
      );
      if (!mounted) return;
      final String dateTag = AppFormatters.localIsoDate(DateTime.now());
      final String fileName = 'stok-produk-$dateTag.csv';
      final String subject =
          '${context.l10n.productsTitle} — $dateTag';

      if (widget.onShareCsv != null) {
        await widget.onShareCsv!(
          csvContent: csv,
          fileName: fileName,
          subject: subject,
          sharePositionOrigin: origin,
        );
      } else {
        await PosCsvExporter.shareCsvFile(
          csvContent: csv,
          fileName: fileName,
          subject: subject,
          sharePositionOrigin: origin,
        );
      }
    } on Object {
      if (mounted) {
        AppToast.show(
          context,
          context.l10n.exportCsvFailed,
          type: ToastType.error,
        );
      }
    } finally {
      if (mounted) {
        isExportingCsvNotifier.value = false;
      }
    }
  }
}
