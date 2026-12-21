import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_product_avatar.dart';
import '../../../../core/widgets/app_quantity_stepper.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../domain/entities/cart_item.dart';
import '../bloc/cart_bloc.dart';

class CartSmartBillChip extends StatelessWidget {
  const CartSmartBillChip({
    required this.label,
    required this.isPrimary,
    required this.onTap,
    super.key,
    this.isSelected = false,
  });

  final String label;
  final bool isPrimary;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color bg = isSelected
        ? AppColors.ink
        : (isPrimary ? AppColors.primarySoft : AppColors.surfaceSecondary);
    final Color fg = isSelected
        ? Colors.white
        : (isPrimary ? AppColors.primaryHover : AppColors.ink);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Text(
            label,
            maxLines: 1,
            style: AppTypography.tabularDigits.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}

class CartLineRow extends StatelessWidget {
  const CartLineRow({
    required this.item,
    required this.availableStock,
    required this.onEditQty,
    required this.onRemove,
    super.key,
  });

  final CartItem item;
  final int? availableStock;
  final VoidCallback onEditQty;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final int? avatarSeed = item.categoryId ?? int.tryParse(item.productId);
    final bool atMaxStock =
        availableStock != null && item.qty >= availableStock!;

    return Dismissible(
      key: ValueKey<String>('cart_line_${item.cartItemId}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) {
        unawaited(HapticFeedback.mediumImpact());
        onRemove();
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.dangerSoft,
          borderRadius: AppRadius.mdAll,
        ),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: AppColors.danger,
          size: 20,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: <Widget>[
            AppProductAvatar(
              name: item.name,
              seed: avatarSeed,
              size: 38,
              borderRadius: 11,
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    item.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.subtitle.copyWith(fontSize: 13.5),
                  ),
                  if (item.isCustom || atMaxStock) ...<Widget>[
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: <Widget>[
                        if (item.isCustom)
                          AppStatusBadge(
                            label: context.l10n.cashierCustomBadge,
                            tone: AppBadgeTone.neutral,
                            compact: true,
                          ),
                        if (atMaxStock)
                          AppStatusBadge(
                            label: context.l10n.cashierMaxStockReached,
                            tone: AppBadgeTone.warning,
                            compact: true,
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 2),
                  if (item.qty > 1)
                    Text(
                      '${AppFormatters.currency(item.price)} × ${item.qty}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.tabularDigits.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  Text(
                    AppFormatters.currency(item.subtotal),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.tabularDigits.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            AppQuantityStepper(
              compact: true,
              value: item.qty,
              canIncrement: !atMaxStock,
              showDeleteAtOne: true,
              onValueTap: onEditQty,
              onDecrement: () {
                if (item.qty <= 1) {
                  onRemove();
                } else {
                  context.read<CartBloc>().add(
                        CartItemQuantityUpdated(
                          cartItemId: item.cartItemId,
                          qty: item.qty - 1,
                        ),
                      );
                }
              },
              onIncrement: () => context.read<CartBloc>().add(
                    CartItemQuantityUpdated(
                      cartItemId: item.cartItemId,
                      qty: item.qty + 1,
                    ),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class CartEditQuantityDialog extends StatefulWidget {
  const CartEditQuantityDialog({
    required this.item,
    super.key,
    this.availableStock,
  });

  final CartItem item;
  final int? availableStock;

  @override
  State<CartEditQuantityDialog> createState() => _CartEditQuantityDialogState();
}

class _CartEditQuantityDialogState extends State<CartEditQuantityDialog> {
  late final TextEditingController _controller;
  final ValueNotifier<String?> _errorNotifier = ValueNotifier<String?>(null);

  @override
  void initState() {
    super.initState();
    final String initialText = widget.item.qty.toString();
    _controller = TextEditingController(text: initialText)
      ..selection = TextSelection(
        baseOffset: 0,
        extentOffset: initialText.length,
      );
  }

  @override
  void dispose() {
    _controller.dispose();
    _errorNotifier.dispose();
    super.dispose();
  }

  void _submit() {
    final int qty = AppFormatters.parseDigits(_controller.text);
    if (qty <= 0) {
      _errorNotifier.value = context.l10n.commonRequiredField;
      return;
    }
    final int? maxAllowed = widget.availableStock ?? widget.item.maxStock;
    if (maxAllowed != null && qty > maxAllowed) {
      _errorNotifier.value = context.l10n.cashierMaxStockError(maxAllowed);
      return;
    }
    Navigator.of(context).pop(qty);
  }

  @override
  Widget build(BuildContext context) {
    final int? maxStock = widget.availableStock ?? widget.item.maxStock;
    return AlertDialog(
      title: Text(context.l10n.cashierEditQuantityTitle),
      content: SizedBox(
        width: context.screen.dialogMaxWidth.clamp(280.0, 360.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                widget.item.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.subtitle,
              ),
              if (maxStock != null) ...<Widget>[
                const SizedBox(height: 4),
                Text(
                  context.l10n.productsStockBadge(maxStock),
                  style: AppTypography.label,
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              ValueListenableBuilder<String?>(
                valueListenable: _errorNotifier,
                builder: (_, String? error, _) {
                  return TextField(
                    controller: _controller,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => _errorNotifier.value = null,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: context.l10n.productsQuantityLabel,
                      errorText: error,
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
        FilledButton(
          onPressed: _submit,
          child: Text(context.l10n.commonSave),
        ),
      ],
    );
  }
}

class CartQrisFullscreenDialog extends StatelessWidget {
  const CartQrisFullscreenDialog({
    required this.imagePath,
    required this.total,
    super.key,
  });

  final String imagePath;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: AppColors.surface,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      context.l10n.cashierQrisPaymentTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.headline,
                    ),
                  ),
                  Material(
                    color: AppColors.surfaceSecondary,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      child: const SizedBox(
                        width: 40,
                        height: 40,
                        child: Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: AppRadius.xlAll,
                          ),
                          child: ClipRRect(
                            borderRadius: AppRadius.mdAll,
                            child: Image.file(
                              File(imagePath),
                              width: context.r(280).clamp(220.0, 340.0),
                              cacheWidth: 560,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          context.l10n.cashierQrisTotalLabel,
                          style: AppTypography.label,
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            AppFormatters.currency(total),
                            style: AppTypography.heroAmount,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(context.l10n.commonClose),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
