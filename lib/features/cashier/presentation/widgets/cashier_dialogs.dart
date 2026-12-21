import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_grouped_list.dart';
import '../../../../core/widgets/app_product_avatar.dart';
import '../../../../core/widgets/app_search_field.dart';
import '../../../../core/widgets/app_surface_card.dart';
import '../../../debts/domain/entities/customer.dart';
import '../../../products/domain/entities/product.dart';
import '../../domain/entities/cart_item.dart';

class CustomProductResult {
  const CustomProductResult({
    required this.name,
    required this.price,
    required this.qty,
  });

  final String name;
  final int price;
  final int qty;
}

class CustomProductDialog extends StatefulWidget {
  const CustomProductDialog({super.key});

  static Future<CustomProductResult?> show(BuildContext context) {
    return showDialog<CustomProductResult>(
      context: context,
      builder: (_) => const CustomProductDialog(),
    );
  }

  @override
  State<CustomProductDialog> createState() => _CustomProductDialogState();
}

class _CustomProductDialogState extends State<CustomProductDialog> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _qtyController = TextEditingController(text: '1');
  final ValueNotifier<String?> _nameErrorNotifier = ValueNotifier<String?>(null);
  final ValueNotifier<String?> _priceErrorNotifier =
      ValueNotifier<String?>(null);

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _qtyController.dispose();
    _nameErrorNotifier.dispose();
    _priceErrorNotifier.dispose();
    super.dispose();
  }

  void _submit() {
    final String name = _nameController.text.trim();
    final int price = AppFormatters.parseDigits(_priceController.text);
    final int qty = AppFormatters.parseDigits(_qtyController.text);
    final String requiredMsg = context.l10n.commonRequiredField;

    _nameErrorNotifier.value = name.isEmpty ? requiredMsg : null;
    _priceErrorNotifier.value = price <= 0 ? requiredMsg : null;
    if (name.isEmpty || price <= 0) return;

    Navigator.of(context).pop(
      CustomProductResult(
        name: name,
        price: price,
        qty: qty > 0 ? qty : 1,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.cashierAddManualProductTitle),
      content: SizedBox(
        width: context.screen.dialogMaxWidth.clamp(280.0, 440.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    flex: 2,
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
                      controller: _qtyController,
                      keyboardType: TextInputType.number,
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: context.l10n.productsQuantityLabel,
                      ),
                    ),
                  ),
                ],
              ),
            ],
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
          child: Text(context.l10n.cashierAddToCart),
        ),
      ],
    );
  }
}

class DuplicateBarcodePickerDialog extends StatelessWidget {
  const DuplicateBarcodePickerDialog({
    required this.barcode,
    required this.products,
    required this.isWholesale,
    super.key,
  });

  final String barcode;
  final List<Product> products;
  final bool isWholesale;

  static Future<Product?> show(
    BuildContext context, {
    required String barcode,
    required List<Product> products,
    required bool isWholesale,
  }) {
    return showDialog<Product>(
      context: context,
      builder: (_) => DuplicateBarcodePickerDialog(
        barcode: barcode,
        products: products,
        isWholesale: isWholesale,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.cashierPickProductTitle),
      content: SizedBox(
        width: context.screen.dialogMaxWidth.clamp(280.0, 460.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                context.l10n.cashierDuplicateBarcodeInfo(
                  barcode,
                  products.length,
                ),
                style: AppTypography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.sm),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: SingleChildScrollView(
                  child: AppGroupedSection(
                    children: products.map((Product p) {
                      final int price =
                          p.effectivePrice(isWholesale: isWholesale);
                      return InkWell(
                        onTap: () => Navigator.of(context).pop(p),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                          child: Row(
                            children: <Widget>[
                              AppProductAvatar(
                                name: p.name,
                                seed: p.categoryId ?? p.id,
                                size: 36,
                                borderRadius: 10,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      p.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.subtitle.copyWith(
                                        fontSize: 13.5,
                                      ),
                                    ),
                                    Text(
                                      p.trackStock
                                          ? '${AppFormatters.currency(price)} · ${context.l10n.productsStockBadge(p.stock)}'
                                          : AppFormatters.currency(price),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.label,
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.add_circle_rounded,
                                color: AppColors.primary,
                                size: 22,
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(growable: false),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.commonCancel),
        ),
      ],
    );
  }
}

class QrisPaymentDialog extends StatelessWidget {
  const QrisPaymentDialog({
    required this.total,
    this.qrisImagePath,
    super.key,
  });

  final int total;
  final String? qrisImagePath;

  static Future<bool> show(
    BuildContext context, {
    required int total,
    String? qrisImagePath,
  }) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => QrisPaymentDialog(
        total: total,
        qrisImagePath: qrisImagePath,
      ),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final bool hasImage =
        qrisImagePath != null && qrisImagePath!.isNotEmpty;

    return AlertDialog(
      title: Text(context.l10n.cashierQrisPaymentTitle),
      content: SizedBox(
        width: context.screen.dialogMaxWidth.clamp(280.0, 440.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (hasImage)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: Image.file(
                      File(qrisImagePath!),
                      width: 220,
                      cacheWidth: 440,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const SizedBox(
                        width: 120,
                        height: 120,
                        child: Icon(
                          Icons.broken_image_outlined,
                          size: 40,
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ),
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Column(
                    children: <Widget>[
                      const Icon(
                        Icons.qr_code_2_rounded,
                        size: 48,
                        color: AppColors.ink,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        context.l10n.cashierQrisNoImage,
                        textAlign: TextAlign.center,
                        style: AppTypography.bodyMuted,
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              Text(
                context.l10n.cashierQrisTotalLabel,
                style: AppTypography.label,
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  AppFormatters.currency(total),
                  style: AppTypography.displayAmount,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                context.l10n.cashierQrisInstruction,
                textAlign: TextAlign.center,
                style: AppTypography.bodyMuted,
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(context.l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(context.l10n.cashierQrisConfirmButton),
        ),
      ],
    );
  }
}

class CustomerPickerDialog extends StatefulWidget {
  const CustomerPickerDialog({
    required this.customers,
    required this.onCreateCustomer,
    super.key,
  });

  final List<Customer> customers;
  final Future<Customer?> Function(String name, String phone) onCreateCustomer;

  static Future<Customer?> show(
    BuildContext context, {
    required List<Customer> customers,
    required Future<Customer?> Function(String name, String phone)
        onCreateCustomer,
  }) {
    return showDialog<Customer>(
      context: context,
      builder: (_) => CustomerPickerDialog(
        customers: customers,
        onCreateCustomer: onCreateCustomer,
      ),
    );
  }

  @override
  State<CustomerPickerDialog> createState() => _CustomerPickerDialogState();
}

class _CustomerPickerDialogState extends State<CustomerPickerDialog> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final ValueNotifier<String> _queryNotifier = ValueNotifier<String>('');
  final ValueNotifier<bool> _showCreateNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<String?> _nameErrorNotifier = ValueNotifier<String?>(null);

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _queryNotifier.dispose();
    _showCreateNotifier.dispose();
    _nameErrorNotifier.dispose();
    super.dispose();
  }

  Future<void> _createAndSelect() async {
    final String name = _nameController.text.trim();
    if (name.isEmpty) {
      _nameErrorNotifier.value = context.l10n.commonRequiredField;
      return;
    }
    final Customer? created = await widget.onCreateCustomer(
      name,
      _phoneController.text.trim(),
    );
    if (created != null && mounted) {
      Navigator.of(context).pop(created);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.cashierSelectCustomerDebtTitle),
      content: SizedBox(
        width: context.screen.dialogMaxWidth.clamp(280.0, 460.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AppSearchField(
                controller: _searchController,
                autofocus: true,
                hintText: context.l10n.debtsSearchCustomerHint,
                onChanged: (String v) {
                  _queryNotifier.value = v.toLowerCase();
                  _showCreateNotifier.value = false;
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              ValueListenableBuilder<String>(
                valueListenable: _queryNotifier,
                builder: (_, String query, _) {
                  final List<Customer> filtered = widget.customers.where(
                    (Customer c) {
                      return c.name.toLowerCase().contains(query) ||
                          c.phone.contains(query);
                    },
                  ).toList(growable: false);

                  if (filtered.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Text(
                        context.l10n.debtsCustomerNotFound,
                        textAlign: TextAlign.center,
                        style: AppTypography.bodyMuted,
                      ),
                    );
                  }

                  return ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 220),
                    child: SingleChildScrollView(
                      child: AppGroupedSection(
                        children: filtered.map((Customer c) {
                          return AppChevronRow(
                            label: c.name,
                            subtitle: c.phone.isNotEmpty ? c.phone : null,
                            onTap: () => Navigator.of(context).pop(c),
                          );
                        }).toList(growable: false),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              ValueListenableBuilder<bool>(
                valueListenable: _showCreateNotifier,
                builder: (_, bool showForm, _) {
                  if (!showForm) {
                    return FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primarySoft,
                        foregroundColor: AppColors.primaryHover,
                      ),
                      onPressed: () => _showCreateNotifier.value = true,
                      icon: const Icon(Icons.person_add_outlined, size: 18),
                      label: Text(context.l10n.debtsNewCustomer),
                    );
                  }
                  return Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        ValueListenableBuilder<String?>(
                          valueListenable: _nameErrorNotifier,
                          builder: (_, String? error, _) {
                            return TextField(
                              controller: _nameController,
                              autofocus: true,
                              onChanged: (_) =>
                                  _nameErrorNotifier.value = null,
                              decoration: InputDecoration(
                                fillColor: AppColors.surface,
                                labelText:
                                    '${context.l10n.debtsCustomerNameLabel} *',
                                errorText: error,
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            fillColor: AppColors.surface,
                            labelText: context.l10n.debtsCustomerPhoneLabel,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: <Widget>[
                            OutlinedButton(
                              onPressed: () =>
                                  _showCreateNotifier.value = false,
                              child: Text(context.l10n.commonCancel),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: FilledButton(
                                onPressed: _createAndSelect,
                                child: Text(context.l10n.commonSave),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.commonCancel),
        ),
      ],
    );
  }
}

class HoldCartNoteDialog extends StatefulWidget {
  const HoldCartNoteDialog({super.key});

  static Future<String?> show(BuildContext context) {
    return showDialog<String>(
      context: context,
      builder: (_) => const HoldCartNoteDialog(),
    );
  }

  @override
  State<HoldCartNoteDialog> createState() => _HoldCartNoteDialogState();
}

class _HoldCartNoteDialogState extends State<HoldCartNoteDialog> {
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.cashierHoldCart),
      content: SizedBox(
        width: context.screen.dialogMaxWidth.clamp(280.0, 420.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                context.l10n.cashierHoldDescription,
                style: AppTypography.bodyMuted,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _noteController,
                autofocus: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (String val) => Navigator.of(context).pop(val),
                decoration: InputDecoration(
                  labelText: context.l10n.cashierHoldNoteLabel,
                  hintText: context.l10n.cashierHoldNoteHint,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_noteController.text),
          child: Text(context.l10n.cashierHoldCart),
        ),
      ],
    );
  }
}

class HeldCartsDialog extends StatelessWidget {
  const HeldCartsDialog({
    required this.heldCarts,
    required this.onDelete,
    required this.onResume,
    super.key,
  });

  final List<HeldCart> heldCarts;
  final ValueChanged<String> onDelete;
  final ValueChanged<String> onResume;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.l10n.cashierHeldCartsTitle),
      content: SizedBox(
        width: context.screen.dialogMaxWidth.clamp(280.0, 460.0),
        child: heldCarts.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  context.l10n.cashierHeldCartEmpty,
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMuted,
                ),
              )
            : ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 380),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: heldCarts.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (BuildContext context, int index) {
                    final HeldCart cart = heldCarts[index];
                    return AppSurfaceCard(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      backgroundColor: AppColors.background,
                      borderRadius: AppRadius.md,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      cart.note,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.subtitle.copyWith(
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${AppFormatters.dateTime(cart.createdAt)} · ${cart.items.length} item',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.label.copyWith(
                                        color: AppColors.textTertiary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                flex: 2,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    AppFormatters.currency(cart.total),
                                    maxLines: 1,
                                    style: AppTypography.price,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: <Widget>[
                              Expanded(
                                flex: 4,
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.danger,
                                    minimumSize: const Size(0, 38),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                  ),
                                  onPressed: () {
                                    onDelete(cart.id);
                                    Navigator.of(context).pop();
                                  },
                                  child: Text(
                                    context.l10n.commonDelete,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                flex: 5,
                                child: FilledButton(
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(0, 38),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                  ),
                                  onPressed: () {
                                    Navigator.of(context).pop();
                                    onResume(cart.id);
                                  },
                                  child: Text(
                                    context.l10n.cashierResume,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
      ),
      actions: <Widget>[
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.commonClose),
        ),
      ],
    );
  }
}
