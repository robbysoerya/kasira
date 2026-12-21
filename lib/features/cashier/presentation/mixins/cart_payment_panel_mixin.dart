import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_confirm_dialog.dart';
import '../../../../core/widgets/app_summary_row.dart';
import '../../../debts/domain/entities/customer.dart';
import '../../../printer/domain/entities/printer_device.dart';
import '../../../settings/domain/entities/app_settings.dart';
import '../../domain/entities/cart_item.dart';
import '../bloc/cart_bloc.dart';
import '../bloc/checkout_bloc.dart';
import '../widgets/cart_payment_panel.dart';
import '../widgets/cart_payment_sections.dart';
import '../widgets/cashier_dialogs.dart';

enum CheckoutStep { review, payment }

/// View lifecycle and checkout action orchestration for [CartPaymentPanel]:
/// step/method notifiers, QRIS image loading, hold/resume/reset, Undo remove,
/// quantity edit, and Cash/QRIS/Debt submission (zero `setState`).
mixin CartPaymentPanelMixin on State<CartPaymentPanel> {
  @protected
  final ValueNotifier<CheckoutStep> stepNotifier =
      ValueNotifier<CheckoutStep>(CheckoutStep.review);
  @protected
  final ValueNotifier<PaymentMethodType> methodNotifier =
      ValueNotifier<PaymentMethodType>(PaymentMethodType.cash);
  @protected
  final ValueNotifier<String?> qrisPathNotifier = ValueNotifier<String?>(null);

  @override
  void initState() {
    super.initState();
    unawaited(loadQrisPath());
  }

  @override
  void dispose() {
    stepNotifier.dispose();
    methodNotifier.dispose();
    qrisPathNotifier.dispose();
    super.dispose();
  }

  @protected
  Future<void> loadQrisPath() async {
    final AppSettingsData settings =
        await widget.settingsRepository.getSettings();
    if (mounted) {
      qrisPathNotifier.value = settings.qrisImagePath;
    }
  }

  @protected
  void goToPaymentStep() {
    unawaited(HapticFeedback.lightImpact());
    methodNotifier.value = PaymentMethodType.cash;
    stepNotifier.value = CheckoutStep.payment;
  }

  @protected
  void goToReviewStep() {
    stepNotifier.value = CheckoutStep.review;
  }

  @protected
  void switchPaymentMethod(BuildContext context, PaymentMethodType next) {
    final PaymentMethodType current = methodNotifier.value;
    if (next == current) return;
    unawaited(HapticFeedback.selectionClick());
    if (next == PaymentMethodType.qris) {
      unawaited(loadQrisPath());
    }
    if (next == PaymentMethodType.debt || current == PaymentMethodType.debt) {
      context.read<CheckoutBloc>().add(const CheckoutPaymentReset());
    }
    methodNotifier.value = next;
  }

  @protected
  void switchToCashPreservingAmount() {
    unawaited(HapticFeedback.selectionClick());
    methodNotifier.value = PaymentMethodType.cash;
  }

  @protected
  List<int> computeSmartCashBills(int total) {
    if (total <= 0) return const <int>[];
    final Set<int> bills = <int>{total};
    const List<int> increments = <int>[5000, 10000, 20000, 50000, 100000];
    for (final int inc in increments) {
      final int rounded = ((total + inc - 1) ~/ inc) * inc;
      if (rounded > total) {
        bills.add(rounded);
      }
    }
    if (total < 100000) bills.add(100000);
    return bills.take(5).toList(growable: false);
  }

  @protected
  Future<void> handleHoldCart(BuildContext context) async {
    final String? note = await HoldCartNoteDialog.show(context);
    if (note == null || !context.mounted) return;
    context.read<CartBloc>().add(CartHeld(note: note));
    context.read<CheckoutBloc>().add(const CheckoutPaymentReset());
    stepNotifier.value = CheckoutStep.review;
  }

  @protected
  Future<void> handleOpenHeldList(BuildContext context) async {
    final CartBloc cartBloc = context.read<CartBloc>();
    await showDialog<void>(
      context: context,
      builder: (_) => HeldCartsDialog(
        heldCarts: cartBloc.state.heldCarts,
        onDelete: (String id) => cartBloc.add(CartHeldDeleted(id)),
        onResume: (String id) async {
          if (cartBloc.state.items.isNotEmpty) {
            final bool ok = await AppConfirmDialog.show(
              context,
              title: context.l10n.cashierHeldCartsTitle,
              message: context.l10n.cashierResumeOverwriteWarning,
              confirmLabel: context.l10n.cashierResumeConfirm,
              icon: Icons.warning_amber_rounded,
            );
            if (!ok || !context.mounted) return;
          }
          cartBloc.add(CartResumed(id));
          context.read<CheckoutBloc>().add(const CheckoutPaymentReset());
          stepNotifier.value = CheckoutStep.review;
        },
      ),
    );
  }

  @protected
  Future<void> handleReset(BuildContext context) async {
    final bool confirmed = await AppConfirmDialog.show(
      context,
      title: context.l10n.cashierConfirmResetTitle,
      message: context.l10n.cashierConfirmResetBody,
      confirmLabel: context.l10n.cashierConfirmResetButton,
      isDestructive: true,
      icon: Icons.warning_amber_rounded,
    );
    if (confirmed && context.mounted) {
      context.read<CartBloc>().add(const CartCleared());
      context.read<CheckoutBloc>().add(const CheckoutPaymentReset());
      stepNotifier.value = CheckoutStep.review;
    }
  }

  @protected
  void removeItemWithUndo(
    BuildContext context,
    CartItem item,
    int index,
  ) {
    final CartBloc cartBloc = context.read<CartBloc>();
    final ScaffoldMessengerState? messenger =
        ScaffoldMessenger.maybeOf(context);
    final String removedLabel = context.l10n.cashierItemRemoved(item.name);
    final String undoLabel = context.l10n.commonUndo;

    cartBloc.add(CartItemRemoved(item.cartItemId));

    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        content: Text(
          removedLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        action: SnackBarAction(
          label: undoLabel,
          onPressed: () {
            cartBloc.add(CartItemRestored(item, index: index));
          },
        ),
      ),
    );
  }

  @protected
  Future<void> openEditQuantityDialog(
    BuildContext context,
    CartItem item, {
    int? availableStock,
  }) async {
    final int? updatedQty = await showDialog<int>(
      context: context,
      builder: (_) => CartEditQuantityDialog(
        item: item,
        availableStock: availableStock,
      ),
    );
    if (updatedQty != null && context.mounted) {
      context.read<CartBloc>().add(
            CartItemQuantityUpdated(
              cartItemId: item.cartItemId,
              qty: updatedQty,
            ),
          );
    }
  }

  @protected
  void handleCashCheckout(BuildContext context) {
    final CartState cart = context.read<CartBloc>().state;
    final CheckoutState checkout = context.read<CheckoutBloc>().state;
    final int payment = checkout.paymentAmount;
    if (cart.items.isEmpty || payment < cart.total) return;

    unawaited(HapticFeedback.mediumImpact());
    context.read<CheckoutBloc>().add(
          CheckoutCashSubmitted(total: cart.total, items: cart.items),
        );
    stepNotifier.value = CheckoutStep.review;
    if (widget.isBottomSheet) {
      Navigator.of(context).pop();
    }
  }

  @protected
  void handleQrisCheckout(BuildContext context) {
    final CartState cart = context.read<CartBloc>().state;
    if (cart.items.isEmpty) return;

    unawaited(HapticFeedback.mediumImpact());
    context.read<CheckoutBloc>().add(
          CheckoutQrisSubmitted(total: cart.total, items: cart.items),
        );
    stepNotifier.value = CheckoutStep.review;
    if (widget.isBottomSheet) {
      Navigator.of(context).pop();
    }
  }

  @protected
  Future<void> openQrisFullscreen(
    BuildContext context, {
    required String imagePath,
    required int total,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (_) => CartQrisFullscreenDialog(
        imagePath: imagePath,
        total: total,
      ),
    );
  }

  @protected
  Future<void> handleDebtCheckout(BuildContext context) async {
    final CartState cart = context.read<CartBloc>().state;
    final CheckoutState checkout = context.read<CheckoutBloc>().state;
    if (cart.items.isEmpty || checkout.paymentAmount >= cart.total) return;

    final List<Customer> customers =
        await widget.debtRepository.watchCustomers().first;
    if (!context.mounted) return;

    final Customer? selected = await CustomerPickerDialog.show(
      context,
      customers: customers,
      onCreateCustomer: (String name, String phone) async {
        final result = await widget.debtRepository.addCustomer(
          name: name,
          phone: phone,
        );
        return result.dataOrNull;
      },
    );

    if (selected == null || !context.mounted) return;

    final int downPayment = checkout.paymentAmount.clamp(0, cart.total);
    final int remainingDebt = cart.total - downPayment;

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(dialogContext.l10n.cashierConfirmDebtTitle),
        content: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: dialogContext.screen.dialogMaxWidth.clamp(280.0, 420.0),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  dialogContext.l10n.cashierRecordDebtFor,
                  style: AppTypography.label,
                ),
                const SizedBox(height: 4),
                Text(
                  selected.name,
                  textAlign: TextAlign.center,
                  style: AppTypography.headline,
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Column(
                    children: <Widget>[
                      AppSummaryRow(
                        label: dialogContext.l10n.cashierTotalPurchase,
                        value: AppFormatters.currency(cart.total),
                      ),
                      if (downPayment > 0) ...<Widget>[
                        const SizedBox(height: 6),
                        AppSummaryRow(
                          label: dialogContext.l10n.cashierDownPayment,
                          value: AppFormatters.currency(downPayment),
                        ),
                      ],
                      const Divider(height: 18),
                      AppSummaryRow(
                        label: dialogContext.l10n.cashierTotalDebt,
                        value: AppFormatters.currency(remainingDebt),
                        isEmphasized: true,
                        valueColor: AppColors.danger,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: <Widget>[
          OutlinedButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(dialogContext.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(dialogContext.l10n.cashierConfirmDebtButton),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      context.read<CheckoutBloc>().add(
            CheckoutDebtSubmitted(
              total: cart.total,
              customer: selected,
              items: cart.items,
            ),
          );
      stepNotifier.value = CheckoutStep.review;
      if (widget.isBottomSheet) {
        Navigator.of(context).pop();
      }
    }
  }
}
