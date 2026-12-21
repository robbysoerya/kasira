import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_product_avatar.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../../../core/widgets/app_summary_row.dart';
import '../../../debts/domain/repositories/debt_repository.dart';
import '../../../printer/domain/entities/printer_device.dart';
import '../../../settings/domain/repositories/settings_repository.dart';
import '../../domain/entities/cart_item.dart';
import '../bloc/cart_bloc.dart';
import '../bloc/checkout_bloc.dart';
import '../mixins/cart_payment_panel_mixin.dart';
import 'cart_payment_sections.dart';
import 'numpad_widget.dart';

/// Clean 2-step checkout panel:
/// - Step 1 (`review`): Borderless hairline order review list with swipe-to-remove,
///   Undo snackbar, tap-to-edit quantity, stock caps, unit × qty breakdown,
///   active Wholesale cue, Hold/Reset, and a single bold CTA (`Lanjutkan Pembayaran`).
/// - Step 2 (`payment`): Dedicated payment tender view with `PopScope` back step,
///   3-tab method switcher (`Tunai` · `QRIS` · `Hutang`), smart quick-cash chips,
///   active DP field + inline keypad on Debt, tap-to-enlarge QRIS preview, and a
///   sticky safe-area docked primary CTA.
///
/// Action handlers & lifecycle live in [CartPaymentPanelMixin] (zero `setState`).
class CartPaymentPanel extends StatefulWidget {
  const CartPaymentPanel({
    required this.debtRepository,
    required this.settingsRepository,
    super.key,
    this.isBottomSheet = false,
  });

  final DebtRepository debtRepository;
  final SettingsRepository settingsRepository;
  final bool isBottomSheet;

  @override
  State<CartPaymentPanel> createState() => _CartPaymentPanelState();
}

class _CartPaymentPanelState extends State<CartPaymentPanel>
    with CartPaymentPanelMixin {
  @override
  Widget build(BuildContext context) {
    return BlocListener<CartBloc, CartState>(
      listenWhen: (CartState prev, CartState curr) =>
          prev.items.isNotEmpty && curr.items.isEmpty,
      listener: (_, _) {
        if (stepNotifier.value == CheckoutStep.payment) {
          goToReviewStep();
        }
      },
      child: Material(
        color: AppColors.surface,
        child: ValueListenableBuilder<CheckoutStep>(
          valueListenable: stepNotifier,
          builder: (BuildContext context, CheckoutStep step, _) {
            return PopScope(
              canPop: step == CheckoutStep.review,
              onPopInvokedWithResult: (bool didPop, _) {
                if (!didPop && stepNotifier.value == CheckoutStep.payment) {
                  goToReviewStep();
                }
              },
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: step == CheckoutStep.review
                    ? _buildReviewStep(context)
                    : _buildPaymentStep(context),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildReviewStep(BuildContext context) {
    return Column(
      key: const ValueKey<String>('step_review'),
      children: <Widget>[
        BlocSelector<
            CartBloc,
            CartState,
            ({
              int itemCount,
              int totalUnits,
              bool isWholesale,
              int heldCount,
            })>(
          selector: (CartState s) => (
            itemCount: s.itemCount,
            totalUnits: s.totalUnits,
            isWholesale: s.isWholesale,
            heldCount: s.heldCarts.length,
          ),
          builder: (
            BuildContext context,
            ({
              int itemCount,
              int totalUnits,
              bool isWholesale,
              int heldCount,
            }) header,
          ) {
            final bool hasItems = header.itemCount > 0;
            return Container(
              padding: EdgeInsets.fromLTRB(
                context.screen.horizontalPadding,
                widget.isBottomSheet ? 0 : AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.sm,
              ),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.divider)),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Flexible(
                              child: Text(
                                context.l10n.cashierCartTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.headline
                                    .copyWith(fontSize: 18),
                              ),
                            ),
                            if (header.isWholesale) ...<Widget>[
                              const SizedBox(width: 8),
                              AppStatusBadge(
                                label: context.l10n.cashierWholesale,
                                tone: AppBadgeTone.primary,
                                compact: true,
                              ),
                            ],
                          ],
                        ),
                        if (hasItems) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                            '${context.l10n.cashierCartItemCount(header.itemCount)} · ${context.l10n.cashierTotalUnits(header.totalUnits)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.label.copyWith(fontSize: 12),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (header.heldCount > 0)
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: ActionChip(
                        avatar: const Icon(
                          Icons.pause_circle_outline_rounded,
                          size: 16,
                          color: AppColors.warning,
                        ),
                        label: Text(
                          '${header.heldCount}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.warning,
                          ),
                        ),
                        backgroundColor: AppColors.warningSoft,
                        visualDensity: VisualDensity.compact,
                        onPressed: () => handleOpenHeldList(context),
                      ),
                    ),
                  if (hasItems) ...<Widget>[
                    IconButton(
                      tooltip: context.l10n.cashierHoldCart,
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                      onPressed: () => handleHoldCart(context),
                      icon: const Icon(
                        Icons.pause_rounded,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 2),
                    IconButton(
                      tooltip: context.l10n.commonReset,
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                      onPressed: () => handleReset(context),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: 20,
                        color: AppColors.danger,
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),

        Expanded(
          child: RepaintBoundary(
            child: BlocSelector<CartBloc, CartState, List<CartItem>>(
              selector: (CartState s) => s.items,
              builder: (BuildContext context, List<CartItem> items) {
                if (items.isEmpty) {
                  return BlocSelector<CartBloc, CartState, int>(
                    selector: (CartState s) => s.heldCarts.length,
                    builder: (BuildContext context, int heldCount) {
                      Widget? emptyAction;
                      if (heldCount > 0) {
                        emptyAction = OutlinedButton.icon(
                          onPressed: () => handleOpenHeldList(context),
                          icon: const Icon(
                            Icons.pause_circle_outline_rounded,
                            size: 18,
                          ),
                          label: Text(
                            context.l10n.cashierOpenHeldCarts(heldCount),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      } else if (widget.isBottomSheet) {
                        emptyAction = OutlinedButton.icon(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.add_shopping_cart_rounded,
                            size: 18,
                          ),
                          label: Text(
                            context.l10n.cashierAddProducts,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }
                      return AppEmptyState(
                        icon: Icons.shopping_bag_outlined,
                        message: context.l10n.cashierCartEmpty,
                        action: emptyAction,
                      );
                    },
                  );
                }

                final CartState cartState = context.read<CartBloc>().state;
                return ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.xs,
                  ),
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, color: AppColors.divider),
                  itemBuilder: (BuildContext context, int index) {
                    final CartItem item = items[index];
                    final int? availableStock =
                        cartState.availableStockFor(item);
                    return CartLineRow(
                      item: item,
                      availableStock: availableStock,
                      onEditQty: () => openEditQuantityDialog(
                        context,
                        item,
                        availableStock: availableStock,
                      ),
                      onRemove: () => removeItemWithUndo(context, item, index),
                    );
                  },
                );
              },
            ),
          ),
        ),

        BlocSelector<CartBloc, CartState, ({bool hasItems, int total})>(
          selector: (CartState s) => (
            hasItems: s.items.isNotEmpty,
            total: s.total,
          ),
          builder: (
            BuildContext context,
            ({bool hasItems, int total}) footer,
          ) {
            if (!footer.hasItems) {
              return const SizedBox.shrink();
            }
            return Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.divider)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    AppSummaryRow(
                      label: context.l10n.cashierTotal,
                      value: AppFormatters.currency(footer.total),
                      isEmphasized: true,
                      valueFontSize: 22,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(double.infinity, 54),
                        backgroundColor: AppColors.ink,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: goToPaymentStep,
                      child: Text(
                        context.l10n.cashierContinueToPayment,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildPaymentStep(BuildContext context) {
    final ({int total, bool hasItems}) cart = context.select(
      (CartBloc b) => (total: b.state.total, hasItems: b.state.items.isNotEmpty),
    );
    final ({int payment, bool isSubmitting}) checkout = context.select(
      (CheckoutBloc b) => (
        payment: b.state.paymentAmount,
        isSubmitting: b.state.isSubmitting,
      ),
    );
    final int total = cart.total;
    final bool hasItems = cart.hasItems;
    final int payment = checkout.payment;
    final bool isSubmitting = checkout.isSubmitting;

    return ValueListenableBuilder<PaymentMethodType>(
      valueListenable: methodNotifier,
      builder: (BuildContext context, PaymentMethodType method, _) {
        return Column(
          key: const ValueKey<String>('step_payment'),
          children: <Widget>[
            Container(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.xs,
                widget.isBottomSheet ? 0 : AppSpacing.sm,
                AppSpacing.xs,
                AppSpacing.xs,
              ),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.divider)),
              ),
              child: SizedBox(
                height: 44,
                child: Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 112),
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.textSecondary,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          onPressed: goToReviewStep,
                          icon: const Icon(Icons.arrow_back_rounded, size: 18),
                          label: Text(
                            context.l10n.cashierCartTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 108),
                      child: Text(
                        context.l10n.cashierPay,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.title,
                      ),
                    ),
                    if (method != PaymentMethodType.qris)
                      Align(
                        alignment: Alignment.centerRight,
                        child: IconButton(
                          constraints: const BoxConstraints(
                            minWidth: 40,
                            minHeight: 40,
                          ),
                          tooltip: context.l10n.commonReset,
                          onPressed: payment > 0
                              ? () => context
                                  .read<CheckoutBloc>()
                                  .add(const CheckoutPaymentReset())
                              : null,
                          icon: Icon(
                            Icons.refresh_rounded,
                            size: 20,
                            color: payment > 0
                                ? AppColors.textSecondary
                                : AppColors.borderStrong,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                0,
              ),
              child: AppSegmentedPill<PaymentMethodType>(
                selected: method,
                onChanged: (PaymentMethodType next) =>
                    switchPaymentMethod(context, next),
                items: <(PaymentMethodType, String)>[
                  (PaymentMethodType.cash, context.l10n.cashierCash),
                  (PaymentMethodType.qris, context.l10n.cashierQris),
                  (PaymentMethodType.debt, context.l10n.cashierDebt),
                ],
              ),
            ),

            Expanded(
              child: switch (method) {
                PaymentMethodType.cash => _buildCashTenderBody(
                    context,
                    total: total,
                    payment: payment,
                    hasItems: hasItems,
                  ),
                PaymentMethodType.qris => _buildQrisTenderBody(
                    context,
                    total: total,
                  ),
                PaymentMethodType.debt => _buildDebtTenderBody(
                    context,
                    total: total,
                    payment: payment,
                    hasItems: hasItems,
                  ),
              },
            ),

            _buildDockedPaymentCta(
              context,
              method: method,
              total: total,
              payment: payment,
              hasItems: hasItems,
              isSubmitting: isSubmitting,
            ),
          ],
        );
      },
    );
  }

  Widget _buildDockedPaymentCta(
    BuildContext context, {
    required PaymentMethodType method,
    required int total,
    required int payment,
    required bool hasItems,
    required bool isSubmitting,
  }) {
    final bool enabled;
    final String label;
    final VoidCallback? onPressed;

    switch (method) {
      case PaymentMethodType.cash:
        enabled = hasItems && payment >= total && !isSubmitting;
        label = context.l10n.cashierConfirmPaymentButton;
        onPressed = enabled ? () => handleCashCheckout(context) : null;
      case PaymentMethodType.qris:
        enabled = hasItems && !isSubmitting;
        label = context.l10n.cashierQrisConfirmButton;
        onPressed = enabled ? () => handleQrisCheckout(context) : null;
      case PaymentMethodType.debt:
        final int remainingDebt = total - payment.clamp(0, total);
        enabled = hasItems && remainingDebt > 0 && !isSubmitting;
        label = context.l10n.cashierSelectCustomerDebtTitle;
        onPressed = enabled ? () => handleDebtCheckout(context) : null;
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: SafeArea(
        top: false,
        child: FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(double.infinity, 54),
            backgroundColor: AppColors.ink,
            foregroundColor: Colors.white,
          ),
          onPressed: onPressed,
          child: isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
        ),
      ),
    );
  }

  Widget _buildCashTenderBody(
    BuildContext context, {
    required int total,
    required int payment,
    required bool hasItems,
  }) {
    final int change = payment - total;
    final List<int> smartBills = computeSmartCashBills(total);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Column(
            children: <Widget>[
              Text(
                '${context.l10n.cashierTotal} · ${AppFormatters.currency(total)}',
                style: AppTypography.label,
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  AppFormatters.currency(payment),
                  style: AppTypography.heroAmount.copyWith(
                    color: payment > 0 ? AppColors.ink : AppColors.textTertiary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 28,
                child: Center(
                  child: payment > 0
                      ? AppStatusBadge(
                          label: change >= 0
                              ? '${context.l10n.cashierChange} ${AppFormatters.currency(change)}'
                              : '${context.l10n.cashierShortage} ${AppFormatters.currency(change.abs())}',
                          tone: change >= 0
                              ? AppBadgeTone.primary
                              : AppBadgeTone.danger,
                        )
                      : Text(
                          context.l10n.cashierEnterAmountHint,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.label.copyWith(
                            color: AppColors.textTertiary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          if (smartBills.isNotEmpty) ...<Widget>[
            Center(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    for (int i = 0; i < smartBills.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(width: 8),
                      CartSmartBillChip(
                        label: i == 0
                            ? context.l10n.cashierExactCash
                            : AppFormatters.currency(smartBills[i]),
                        isPrimary: i == 0,
                        isSelected: payment == smartBills[i],
                        onTap: () {
                          unawaited(HapticFeedback.selectionClick());
                          context.read<CheckoutBloc>().add(
                                CheckoutExactCashApplied(smartBills[i]),
                              );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],

          CashierNumPad(
            showActionRow: false,
            onKeyPressed: (String key) => context
                .read<CheckoutBloc>()
                .add(CheckoutNumpadKeyPressed(key)),
            onClearAll: () => context
                .read<CheckoutBloc>()
                .add(const CheckoutPaymentReset()),
            onExactCash: () => context
                .read<CheckoutBloc>()
                .add(CheckoutExactCashApplied(total)),
            onReset: () => handleReset(context),
            resetEnabled: hasItems || payment > 0,
          ),
        ],
      ),
    );
  }

  Widget _buildQrisTenderBody(
    BuildContext context, {
    required int total,
  }) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: ValueListenableBuilder<String?>(
        valueListenable: qrisPathNotifier,
        builder: (_, String? qrisPath, _) {
          final bool hasImage = qrisPath != null && qrisPath.isNotEmpty;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Center(
                child: hasImage
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Material(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(AppRadius.xl),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => openQrisFullscreen(
                                context,
                                imagePath: qrisPath,
                                total: total,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.sm),
                                child: ClipRRect(
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.md),
                                  child: Image.file(
                                    File(qrisPath),
                                    width: 200,
                                    cacheWidth: 400,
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
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          InkWell(
                            borderRadius: AppRadius.pillAll,
                            onTap: () => openQrisFullscreen(
                              context,
                              imagePath: qrisPath,
                              total: total,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  const Icon(
                                    Icons.zoom_out_map_rounded,
                                    size: 14,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    context.l10n.cashierTapToEnlargeQr,
                                    style: AppTypography.label.copyWith(
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      )
                    : Container(
                        width: 200,
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(AppRadius.xl),
                        ),
                        child: Column(
                          children: <Widget>[
                            const Icon(
                              Icons.qr_code_2_rounded,
                              size: 56,
                              color: AppColors.ink,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              context.l10n.cashierQrisNoImage,
                              textAlign: TextAlign.center,
                              style: AppTypography.label.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                context.l10n.cashierQrisTotalLabel,
                textAlign: TextAlign.center,
                style: AppTypography.label,
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  AppFormatters.currency(total),
                  textAlign: TextAlign.center,
                  style: AppTypography.heroAmount,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                context.l10n.cashierQrisInstruction,
                textAlign: TextAlign.center,
                style: AppTypography.bodyMuted,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDebtTenderBody(
    BuildContext context, {
    required int total,
    required int payment,
    required bool hasItems,
  }) {
    final int remaining = (total - payment).clamp(0, total);
    final bool isZeroDebt = hasItems && payment >= total;
    final int dp25 = (total * 0.25).round();
    final int dp50 = (total * 0.50).round();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            context.l10n.cashierTotalDebt,
            textAlign: TextAlign.center,
            style: AppTypography.label,
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              AppFormatters.currency(remaining),
              textAlign: TextAlign.center,
              style: AppTypography.heroAmount.copyWith(
                color: isZeroDebt ? AppColors.textTertiary : AppColors.danger,
              ),
            ),
          ),
          if (isZeroDebt) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: AppColors.warningSoft,
                borderRadius: AppRadius.mdAll,
                border: Border.all(color: AppColors.warningBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: AppColors.warning,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          context.l10n.cashierDebtZeroWarning,
                          style: AppTypography.label.copyWith(
                            color: AppColors.warning,
                            fontWeight: FontWeight.w500,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Material(
                      color: AppColors.ink,
                      shape: const StadiumBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: switchToCashPreservingAmount,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          child: Text(
                            context.l10n.cashierSwitchToCash,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: AppRadius.mdAll,
            ),
            child: Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 2,
                  ),
                  child: AppSummaryRow(
                    label: context.l10n.cashierTotalPurchase,
                    value: AppFormatters.currency(total),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.smAll,
                    border: Border.all(
                      color: isZeroDebt
                          ? AppColors.warning
                          : AppColors.primary.withValues(alpha: 0.45),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.dialpad_rounded,
                        size: 14,
                        color: isZeroDebt
                            ? AppColors.warning
                            : AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          context.l10n.cashierDownPayment,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isZeroDebt
                                ? AppColors.warning
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: <Widget>[
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  AppFormatters.currency(payment),
                                  maxLines: 1,
                                  style: AppTypography.tabularDigits.copyWith(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: isZeroDebt
                                        ? AppColors.warning
                                        : (payment > 0
                                            ? AppColors.success
                                            : AppColors.textTertiary),
                                  ),
                                ),
                              ),
                            ),
                            if (payment > 0) ...<Widget>[
                              const SizedBox(width: 4),
                              Material(
                                color: AppColors.surfaceSecondary,
                                shape: const CircleBorder(),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () {
                                    unawaited(HapticFeedback.selectionClick());
                                    context
                                        .read<CheckoutBloc>()
                                        .add(const CheckoutPaymentReset());
                                  },
                                  child: const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 14,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          Center(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  CartSmartBillChip(
                    label: context.l10n.cashierNoDownPayment,
                    isPrimary: true,
                    isSelected: payment == 0,
                    onTap: () {
                      unawaited(HapticFeedback.selectionClick());
                      context
                          .read<CheckoutBloc>()
                          .add(const CheckoutPaymentReset());
                    },
                  ),
                  if (dp25 > 0 && dp25 < total) ...<Widget>[
                    const SizedBox(width: 8),
                    CartSmartBillChip(
                      label: 'DP 25% · ${AppFormatters.currency(dp25)}',
                      isPrimary: false,
                      isSelected: payment == dp25,
                      onTap: () {
                        unawaited(HapticFeedback.selectionClick());
                        context
                            .read<CheckoutBloc>()
                            .add(CheckoutExactCashApplied(dp25));
                      },
                    ),
                  ],
                  if (dp50 > 0 && dp50 < total && dp50 != dp25) ...<Widget>[
                    const SizedBox(width: 8),
                    CartSmartBillChip(
                      label: 'DP 50% · ${AppFormatters.currency(dp50)}',
                      isPrimary: false,
                      isSelected: payment == dp50,
                      onTap: () {
                        unawaited(HapticFeedback.selectionClick());
                        context
                            .read<CheckoutBloc>()
                            .add(CheckoutExactCashApplied(dp50));
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),

          CashierNumPad(
            showActionRow: false,
            onKeyPressed: (String key) => context
                .read<CheckoutBloc>()
                .add(CheckoutNumpadKeyPressed(key)),
            onClearAll: () => context
                .read<CheckoutBloc>()
                .add(const CheckoutPaymentReset()),
            onExactCash: () => context
                .read<CheckoutBloc>()
                .add(CheckoutExactCashApplied(total)),
            onReset: () => handleReset(context),
            resetEnabled: hasItems || payment > 0,
          ),
        ],
      ),
    );
  }
}
