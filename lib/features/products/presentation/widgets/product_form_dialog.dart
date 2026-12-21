import 'package:material_ui/material_ui.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_product_avatar.dart';
import '../../../../core/widgets/app_sheet_header.dart';
import '../../../../core/widgets/barcode_scanner_sheet.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../categories/presentation/widgets/category_picker_sheet.dart';
import '../../domain/entities/product.dart';

class ProductFormDialog extends StatefulWidget {
  const ProductFormDialog({
    required this.categories,
    required this.title,
    super.key,
    this.initialProduct,
    this.initialBarcode,
    this.clearBarcodeOnInit = false,
    this.isBottomSheet = false,
    this.onScanBarcode,
  });

  final List<Category> categories;
  final String title;
  final Product? initialProduct;
  final String? initialBarcode;
  final bool clearBarcodeOnInit;
  final bool isBottomSheet;
  final BarcodeScannerInvoker? onScanBarcode;

  /// Presents as a keyboard-safe modal bottom sheet on compact phones and as
  /// a centered dialog on tablets.
  static Future<ProductInput?> show(
    BuildContext context, {
    required List<Category> categories,
    required String title,
    Product? initialProduct,
    String? initialBarcode,
    bool clearBarcodeOnInit = false,
    BarcodeScannerInvoker? onScanBarcode,
  }) {
    if (context.isCompact) {
      return showModalBottomSheet<ProductInput>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => ProductFormDialog(
          categories: categories,
          title: title,
          initialProduct: initialProduct,
          initialBarcode: initialBarcode,
          clearBarcodeOnInit: clearBarcodeOnInit,
          isBottomSheet: true,
          onScanBarcode: onScanBarcode,
        ),
      );
    }

    return showDialog<ProductInput>(
      context: context,
      builder: (_) => ProductFormDialog(
        categories: categories,
        title: title,
        initialProduct: initialProduct,
        initialBarcode: initialBarcode,
        clearBarcodeOnInit: clearBarcodeOnInit,
        onScanBarcode: onScanBarcode,
      ),
    );
  }

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _barcodeController;
  late final TextEditingController _priceController;
  late final TextEditingController _wholesaleController;
  late final TextEditingController _stockController;
  late final TextEditingController _lowStockController;

  late final ValueNotifier<int?> _categoryIdNotifier;
  late final ValueNotifier<bool> _trackStockNotifier;
  final ValueNotifier<String?> _nameErrorNotifier = ValueNotifier<String?>(null);
  final ValueNotifier<String?> _priceErrorNotifier =
      ValueNotifier<String?>(null);

  @override
  void initState() {
    super.initState();
    final Product? p = widget.initialProduct;
    _nameController = TextEditingController(text: p?.name ?? '');
    _barcodeController = TextEditingController(
      text: widget.clearBarcodeOnInit
          ? ''
          : (widget.initialBarcode ?? p?.barcode ?? ''),
    );
    _priceController = TextEditingController(
      text: p != null ? p.price.toString() : '',
    );
    _wholesaleController = TextEditingController(
      text: p != null ? p.wholesalePrice.toString() : '',
    );
    _stockController = TextEditingController(
      text: p != null ? p.stock.toString() : '0',
    );
    _lowStockController = TextEditingController(
      text: p != null ? p.lowStockThreshold.toString() : '0',
    );
    _categoryIdNotifier = ValueNotifier<int?>(p?.categoryId);
    _trackStockNotifier = ValueNotifier<bool>(p?.trackStock ?? false);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _barcodeController.dispose();
    _priceController.dispose();
    _wholesaleController.dispose();
    _stockController.dispose();
    _lowStockController.dispose();
    _categoryIdNotifier.dispose();
    _trackStockNotifier.dispose();
    _nameErrorNotifier.dispose();
    _priceErrorNotifier.dispose();
    super.dispose();
  }

  void _submit() {
    final String name = _nameController.text.trim();
    final int price = AppFormatters.parseDigits(_priceController.text);
    final String requiredMsg = context.l10n.commonRequiredField;

    _nameErrorNotifier.value = name.isEmpty ? requiredMsg : null;
    _priceErrorNotifier.value = price <= 0 ? requiredMsg : null;
    if (name.isEmpty || price <= 0) return;

    final int wholesale = AppFormatters.parseDigits(_wholesaleController.text);
    final bool trackStock = _trackStockNotifier.value;

    Navigator.of(context).pop(
      ProductInput(
        name: name,
        categoryId: _categoryIdNotifier.value,
        price: price,
        wholesalePrice: wholesale > 0 ? wholesale : price,
        stock: trackStock ? AppFormatters.parseDigits(_stockController.text) : 0,
        lowStockThreshold: trackStock
            ? AppFormatters.parseDigits(_lowStockController.text)
            : 0,
        barcode: _barcodeController.text.trim().isEmpty
            ? null
            : _barcodeController.text.trim(),
        trackStock: trackStock,
      ),
    );
  }

  Future<void> _pickCategory(
    BuildContext context,
    int? currentCategoryId,
  ) async {
    FocusScope.of(context).unfocus();
    final CategoryPickerResult? result = await CategoryPickerSheet.show(
      context,
      categories: widget.categories,
      selectedCategoryId: currentCategoryId,
      nullOptionLabel: context.l10n.commonNoCategory,
      nullOptionIcon: Icons.label_off_outlined,
    );
    if (result != null && mounted) {
      _categoryIdNotifier.value = result.categoryId;
    }
  }

  Future<void> _scanBarcode(BuildContext context) async {
    FocusScope.of(context).unfocus();
    final String? scanned = widget.onScanBarcode != null
        ? await widget.onScanBarcode!(context)
        : await BarcodeScannerSheet.show(context);
    if (!mounted || scanned == null) return;
    final String clean = scanned.trim();
    if (clean.isNotEmpty) {
      _barcodeController.text = clean;
      _barcodeController.selection = TextSelection.collapsed(
        offset: clean.length,
      );
    }
  }

  Widget _buildFormFields(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ValueListenableBuilder<String?>(
          valueListenable: _nameErrorNotifier,
          builder: (_, String? error, _) {
            return TextField(
              controller: _nameController,
              autofocus: true,
              textInputAction: TextInputAction.next,
              onChanged: (_) => _nameErrorNotifier.value = null,
              decoration: InputDecoration(
                labelText: '${context.l10n.productsNameLabel} *',
                errorText: error,
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        ValueListenableBuilder<int?>(
          valueListenable: _categoryIdNotifier,
          builder: (_, int? selectedCategoryId, _) {
            Category? selectedCategory;
            for (final Category c in widget.categories) {
              if (c.id == selectedCategoryId) {
                selectedCategory = c;
                break;
              }
            }
            final String? selectedLabel = selectedCategory != null
                ? AppFormatters.capitalize(selectedCategory.name)
                : null;

            return InkWell(
              borderRadius: AppRadius.mdAll,
              onTap: () => _pickCategory(context, selectedCategory?.id),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: context.l10n.productsCategoryLabel,
                ),
                child: Row(
                  children: <Widget>[
                    if (selectedCategory != null &&
                        selectedLabel != null) ...<Widget>[
                      AppProductAvatar(
                        name: selectedLabel,
                        seed: selectedCategory.id,
                        size: 22,
                        borderRadius: 6,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          selectedLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodyMedium,
                        ),
                      ),
                      const SizedBox(width: 4),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _categoryIdNotifier.value = null,
                        child: const Padding(
                          padding: EdgeInsets.all(2),
                          child: Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                    ] else
                      Expanded(
                        child: Text(
                          context.l10n.commonNoCategory,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodyMuted,
                        ),
                      ),
                    const Icon(
                      Icons.unfold_more_rounded,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _barcodeController,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: context.l10n.productsBarcodeLabel,
            prefixIcon: const Icon(Icons.qr_code_2_rounded, size: 20),
            suffixIcon: IconButton(
              tooltip: context.l10n.scannerCameraTooltip,
              onPressed: () => _scanBarcode(context),
              icon: const Icon(
                Icons.qr_code_scanner_rounded,
                size: 20,
                color: AppColors.primary,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: ValueListenableBuilder<String?>(
                valueListenable: _priceErrorNotifier,
                builder: (_, String? error, _) {
                  return TextField(
                    controller: _priceController,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => _priceErrorNotifier.value = null,
                    decoration: InputDecoration(
                      labelText: '${context.l10n.productsPriceLabel} *',
                      errorText: error,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: TextField(
                controller: _wholesaleController,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: context.l10n.productsWholesalePriceLabel,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ValueListenableBuilder<bool>(
          valueListenable: _trackStockNotifier,
          builder: (_, bool trackStock, _) {
            return Material(
              color: AppColors.background,
              borderRadius: AppRadius.mdAll,
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      value: trackStock,
                      onChanged: (bool value) =>
                          _trackStockNotifier.value = value,
                      title: Text(
                        context.l10n.productsTrackStockLabel,
                        style: AppTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (trackStock) ...<Widget>[
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextField(
                              controller: _stockController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                fillColor: AppColors.surface,
                                labelText:
                                    context.l10n.productsInitialStockLabel,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: TextField(
                              controller: _lowStockController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                fillColor: AppColors.surface,
                                labelText: context
                                    .l10n.productsLowStockThresholdLabel,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isBottomSheet) {
      final double keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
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
              maxHeight: MediaQuery.sizeOf(context).height * 0.85,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                AppSheetHeader(
                  title: widget.title,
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
                const SizedBox(height: AppSpacing.md),
                Flexible(
                  child: SingleChildScrollView(
                    child: _buildFormFields(context),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(context.l10n.commonCancel),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        onPressed: _submit,
                        child: Text(context.l10n.commonSave),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: context.screen.dialogMaxWidth,
        child: SingleChildScrollView(child: _buildFormFields(context)),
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
