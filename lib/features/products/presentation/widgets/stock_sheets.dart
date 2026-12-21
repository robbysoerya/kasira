import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_product_avatar.dart';
import '../../../../core/widgets/app_sheet_header.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/stock_movement.dart';

/// Result returned from [StockAdjustSheet].
class StockAdjustmentInput {
  const StockAdjustmentInput({
    required this.mode,
    required this.quantity,
    required this.note,
  });

  final StockAdjustmentMode mode;
  final int quantity;
  final String note;
}

/// View lifecycle, controllers, and live preview calculations for
/// [StockAdjustSheet] (zero `setState` calls).
mixin StockAdjustSheetMixin on State<StockAdjustSheet> {
  @protected
  final ValueNotifier<StockAdjustmentMode> modeNotifier =
      ValueNotifier<StockAdjustmentMode>(StockAdjustmentMode.restock);
  @protected
  final TextEditingController qtyController = TextEditingController();
  @protected
  final TextEditingController noteController = TextEditingController();
  @protected
  final ValueNotifier<String?> qtyErrorNotifier = ValueNotifier<String?>(null);
  @protected
  final ValueNotifier<int?> parsedQtyNotifier = ValueNotifier<int?>(null);

  @override
  void initState() {
    super.initState();
    qtyController.addListener(_onQtyTextChanged);
  }

  @override
  void dispose() {
    qtyController
      ..removeListener(_onQtyTextChanged)
      ..dispose();
    noteController.dispose();
    modeNotifier.dispose();
    qtyErrorNotifier.dispose();
    parsedQtyNotifier.dispose();
    super.dispose();
  }

  void _onQtyTextChanged() {
    final String raw = qtyController.text.trim();
    parsedQtyNotifier.value =
        raw.isEmpty ? null : AppFormatters.parseDigits(raw);
    if (qtyErrorNotifier.value != null) {
      qtyErrorNotifier.value = null;
    }
  }

  @protected
  void selectMode(StockAdjustmentMode next) {
    if (modeNotifier.value == next) return;
    unawaited(HapticFeedback.selectionClick());
    modeNotifier.value = next;
    qtyErrorNotifier.value = null;
    if (next == StockAdjustmentMode.setExact &&
        qtyController.text.trim().isEmpty) {
      qtyController.text = widget.product.stock.toString();
      qtyController.selection = TextSelection.collapsed(
        offset: qtyController.text.length,
      );
    } else if (next != StockAdjustmentMode.setExact &&
        qtyController.text.trim() == widget.product.stock.toString()) {
      qtyController.clear();
    }
  }

  @protected
  void addPresetQuantity(int increment) {
    unawaited(HapticFeedback.selectionClick());
    final int current = AppFormatters.parseDigits(qtyController.text);
    final int next = current + increment;
    qtyController.text = next.toString();
    qtyController.selection = TextSelection.collapsed(
      offset: qtyController.text.length,
    );
  }

  @protected
  ({int nextStock, int delta}) computePreview(
    StockAdjustmentMode mode,
    int? parsedQty,
  ) {
    final int current = widget.product.stock;
    if (parsedQty == null) {
      return (nextStock: current, delta: 0);
    }
    final int next = switch (mode) {
      StockAdjustmentMode.restock => current + parsedQty,
      StockAdjustmentMode.deduct => math.max(0, current - parsedQty),
      StockAdjustmentMode.setExact => math.max(0, parsedQty),
    };
    return (nextStock: next, delta: next - current);
  }

  @protected
  void submit(BuildContext context) {
    final StockAdjustmentMode mode = modeNotifier.value;
    final String raw = qtyController.text.trim();
    if (raw.isEmpty) {
      qtyErrorNotifier.value = context.l10n.commonRequiredField;
      return;
    }
    final int qty = AppFormatters.parseDigits(raw);
    if (mode == StockAdjustmentMode.deduct && widget.product.stock <= 0) {
      qtyErrorNotifier.value = context.l10n.productsStockAlreadyEmpty;
      return;
    }
    if (mode != StockAdjustmentMode.setExact && qty <= 0) {
      qtyErrorNotifier.value = context.l10n.productsStockQtyInvalid;
      return;
    }

    unawaited(HapticFeedback.lightImpact());
    Navigator.of(context).pop(
      StockAdjustmentInput(
        mode: mode,
        quantity: qty,
        note: noteController.text.trim(),
      ),
    );
  }
}

/// Modal bottom sheet (phone) / dialog (tablet) for restocking, deducting, or
/// running exact physical stock counts (opname) with an optional audit note.
class StockAdjustSheet extends StatefulWidget {
  const StockAdjustSheet({
    required this.product,
    super.key,
    this.isBottomSheet = true,
  });

  final Product product;
  final bool isBottomSheet;

  static Future<StockAdjustmentInput?> show(
    BuildContext context, {
    required Product product,
  }) {
    if (context.isCompact) {
      return showModalBottomSheet<StockAdjustmentInput>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => StockAdjustSheet(product: product, isBottomSheet: true),
      );
    }
    return showDialog<StockAdjustmentInput>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.xlAll),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: context.screen.dialogMaxWidth,
          ),
          child: StockAdjustSheet(product: product, isBottomSheet: false),
        ),
      ),
    );
  }

  @override
  State<StockAdjustSheet> createState() => _StockAdjustSheetState();
}

class _StockAdjustSheetState extends State<StockAdjustSheet>
    with StockAdjustSheetMixin {
  @override
  Widget build(BuildContext context) {
    final double keyboardInset =
        widget.isBottomSheet ? MediaQuery.viewInsetsOf(context).bottom : 0;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          widget.isBottomSheet ? 0 : AppSpacing.lg,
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
                title: context.l10n.productsStockAdjustTitle,
                subtitle: widget.product.name,
                trailing: _CircleCloseButton(
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Flexible(
                child: SingleChildScrollView(
                  child: ValueListenableBuilder<StockAdjustmentMode>(
                    valueListenable: modeNotifier,
                    builder:
                        (BuildContext context, StockAdjustmentMode mode, _) {
                      final String qtyLabel = switch (mode) {
                        StockAdjustmentMode.restock =>
                          context.l10n.productsStockQtyInLabel,
                        StockAdjustmentMode.deduct =>
                          context.l10n.productsStockQtyOutLabel,
                        StockAdjustmentMode.setExact =>
                          context.l10n.productsStockQtySetLabel,
                      };

                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          AppSegmentedPill<StockAdjustmentMode>(
                            items: <(StockAdjustmentMode, String)>[
                              (
                                StockAdjustmentMode.restock,
                                context.l10n.productsStockModeIn,
                              ),
                              (
                                StockAdjustmentMode.deduct,
                                context.l10n.productsStockModeOut,
                              ),
                              (
                                StockAdjustmentMode.setExact,
                                context.l10n.productsStockModeSet,
                              ),
                            ],
                            selected: mode,
                            onChanged: selectMode,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          ValueListenableBuilder<String?>(
                            valueListenable: qtyErrorNotifier,
                            builder: (_, String? errorText, _) {
                              return TextField(
                                controller: qtyController,
                                autofocus: true,
                                keyboardType: TextInputType.number,
                                textInputAction: TextInputAction.next,
                                inputFormatters: <TextInputFormatter>[
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: InputDecoration(
                                  labelText: qtyLabel,
                                  errorText: errorText,
                                  suffixText: context.l10n.productsStockCurrent(
                                    widget.product.stock,
                                  ),
                                ),
                              );
                            },
                          ),
                          if (mode == StockAdjustmentMode.restock) ...<Widget>[
                            const SizedBox(height: AppSpacing.xs),
                            Wrap(
                              spacing: AppSpacing.xs,
                              runSpacing: AppSpacing.xs,
                              children: <int>[5, 10, 24, 50]
                                  .map(
                                    (int preset) => ActionChip(
                                      visualDensity: VisualDensity.compact,
                                      backgroundColor: AppColors.surfaceSecondary,
                                      side: BorderSide.none,
                                      shape: const StadiumBorder(),
                                      label: Text(
                                        '+$preset',
                                        style: AppTypography.label.copyWith(
                                          color: AppColors.ink,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures:
                                              AppTypography.tabularFeatures,
                                        ),
                                      ),
                                      onPressed: () =>
                                          addPresetQuantity(preset),
                                    ),
                                  )
                                  .toList(growable: false),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.sm),
                          ValueListenableBuilder<int?>(
                            valueListenable: parsedQtyNotifier,
                            builder: (_, int? parsedQty, _) {
                              final ({int nextStock, int delta}) preview =
                                  computePreview(mode, parsedQty);
                              final Color bg;
                              final Color fg;
                              if (preview.delta > 0) {
                                bg = AppColors.successSoft;
                                fg = AppColors.success;
                              } else if (preview.delta < 0) {
                                bg = AppColors.dangerSoft;
                                fg = AppColors.danger;
                              } else {
                                bg = AppColors.background;
                                fg = AppColors.textSecondary;
                              }
                              final String deltaStr = preview.delta > 0
                                  ? '+${preview.delta}'
                                  : '${preview.delta}';

                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: bg,
                                  borderRadius: AppRadius.mdAll,
                                ),
                                child: Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Text(
                                        context.l10n.productsStockPreviewLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.label.copyWith(
                                          color: fg,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerRight,
                                        child: Text(
                                          '${widget.product.stock} → ${preview.nextStock} ($deltaStr)',
                                          style: AppTypography.subtitle.copyWith(
                                            color: fg,
                                            fontWeight: FontWeight.w700,
                                            fontFeatures:
                                                AppTypography.tabularFeatures,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          TextField(
                            controller: noteController,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => submit(context),
                            decoration: InputDecoration(
                              labelText: context.l10n.debtsNoteOptional,
                              hintText: context.l10n.productsStockNoteHint,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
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
                      onPressed: () => submit(context),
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
}

/// Asynchronous loading state for [StockMovementHistorySheet].
class StockMovementsViewState {
  const StockMovementsViewState({
    this.isLoading = true,
    this.movements = const <StockMovementRecord>[],
    this.hasError = false,
  });

  final bool isLoading;
  final List<StockMovementRecord> movements;
  final bool hasError;
}

/// Lifecycle & data loader mixin for [StockMovementHistorySheet]
/// (zero `setState` calls).
mixin StockMovementHistorySheetMixin on State<StockMovementHistorySheet> {
  @protected
  final ValueNotifier<StockMovementsViewState> viewStateNotifier =
      ValueNotifier<StockMovementsViewState>(const StockMovementsViewState());

  @override
  void initState() {
    super.initState();
    unawaited(reloadMovements());
  }

  @override
  void dispose() {
    viewStateNotifier.dispose();
    super.dispose();
  }

  @protected
  Future<void> reloadMovements() async {
    viewStateNotifier.value = const StockMovementsViewState(isLoading: true);
    try {
      final List<StockMovementRecord> rows = await widget.loadMovements();
      if (!mounted) return;
      viewStateNotifier.value = StockMovementsViewState(
        isLoading: false,
        movements: rows,
      );
    } on Object {
      if (!mounted) return;
      viewStateNotifier.value = const StockMovementsViewState(
        isLoading: false,
        hasError: true,
      );
    }
  }
}

/// Chronological stock movement ledger drill-down for a single product.
class StockMovementHistorySheet extends StatefulWidget {
  const StockMovementHistorySheet({
    required this.product,
    required this.loadMovements,
    super.key,
    this.onRequestAdjust,
  });

  final Product product;
  final Future<List<StockMovementRecord>> Function() loadMovements;
  final VoidCallback? onRequestAdjust;

  static Future<void> show(
    BuildContext context, {
    required Product product,
    required Future<List<StockMovementRecord>> Function() loadMovements,
    VoidCallback? onRequestAdjust,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => StockMovementHistorySheet(
        product: product,
        loadMovements: loadMovements,
        onRequestAdjust: onRequestAdjust,
      ),
    );
  }

  @override
  State<StockMovementHistorySheet> createState() =>
      _StockMovementHistorySheetState();
}

class _StockMovementHistorySheetState extends State<StockMovementHistorySheet>
    with StockMovementHistorySheetMixin {
  @override
  Widget build(BuildContext context) {
    final Product product = widget.product;
    final AppBadgeTone stockTone = product.isOutOfStock
        ? AppBadgeTone.danger
        : (product.isLowStock ? AppBadgeTone.warning : AppBadgeTone.success);

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.82,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AppSheetHeader(
                title: context.l10n.productsStockHistoryTitle,
                subtitle: product.name,
                trailing: _CircleCloseButton(
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: AppRadius.mdAll,
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xxs,
                  children: <Widget>[
                    AppStatusBadge(
                      label: context.l10n.productsStockCurrent(
                        product.stock,
                      ),
                      tone: stockTone,
                      showDot: true,
                    ),
                    if (widget.onRequestAdjust != null)
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () {
                          Navigator.of(context).pop();
                          widget.onRequestAdjust?.call();
                        },
                        icon: const Icon(Icons.tune_rounded, size: 16),
                        label: Text(
                          context.l10n.productsRestockAction,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Flexible(
                child: ValueListenableBuilder<StockMovementsViewState>(
                  valueListenable: viewStateNotifier,
                  builder:
                      (BuildContext context, StockMovementsViewState state, _) {
                    if (state.isLoading) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    if (state.hasError) {
                      return AppEmptyState(
                        icon: Icons.error_outline_rounded,
                        message: context.l10n.errorDatabase,
                        action: OutlinedButton(
                          onPressed: reloadMovements,
                          child: Text(context.l10n.commonRetry),
                        ),
                      );
                    }
                    if (state.movements.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.lg,
                        ),
                        child: AppEmptyState(
                          icon: Icons.history_rounded,
                          message: context.l10n.productsStockHistoryEmpty,
                        ),
                      );
                    }

                    return DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: AppRadius.lgAll,
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.all(AppSpacing.xs),
                        itemCount: state.movements.length,
                        separatorBuilder: (_, _) => const Divider(
                          height: 1,
                          thickness: 1,
                          indent: 52,
                          color: AppColors.divider,
                        ),
                        itemBuilder: (BuildContext context, int index) {
                          return _StockMovementRow(
                            movement: state.movements[index],
                          );
                        },
                      ),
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

class _StockMovementRow extends StatelessWidget {
  const _StockMovementRow({required this.movement});

  final StockMovementRecord movement;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color iconColor, Color iconBg, String title) =
        switch (movement.kind) {
      StockMovementKind.sale => (
          Icons.shopping_bag_outlined,
          AppColors.ink,
          AppColors.surfaceSecondary,
          context.l10n.productsStockReasonSale,
        ),
      StockMovementKind.restock => (
          Icons.add_box_outlined,
          AppColors.success,
          AppColors.successSoft,
          context.l10n.productsStockReasonRestock,
        ),
      StockMovementKind.deduct => (
          Icons.indeterminate_check_box_outlined,
          AppColors.danger,
          AppColors.dangerSoft,
          context.l10n.productsStockReasonDeduct,
        ),
      StockMovementKind.opname => (
          Icons.fact_check_outlined,
          AppColors.primary,
          AppColors.primarySoft,
          context.l10n.productsStockReasonOpname,
        ),
      StockMovementKind.voidRestore => (
          Icons.restore_rounded,
          AppColors.warning,
          AppColors.warningSoft,
          context.l10n.productsStockReasonVoid,
        ),
      StockMovementKind.manual => (
          Icons.tune_rounded,
          AppColors.textSecondary,
          AppColors.surfaceSecondary,
          context.l10n.productsStockReasonManual,
        ),
    };

    final String deltaText =
        movement.delta > 0 ? '+${movement.delta}' : '${movement.delta}';
    final Color deltaColor = movement.delta > 0
        ? AppColors.success
        : (movement.delta < 0 ? AppColors.danger : AppColors.textSecondary);

    final List<String> metaParts = <String>[
      AppFormatters.dateTime(movement.createdAt),
      if (movement.transactionId != null &&
          movement.note.isEmpty)
        AppFormatters.transactionId(movement.transactionId!),
      if (movement.note.isNotEmpty) movement.note,
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: 10,
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 17, color: iconColor),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  metaParts.join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.label.copyWith(
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            deltaText,
            style: AppTypography.subtitle.copyWith(
              color: deltaColor,
              fontWeight: FontWeight.w700,
              fontFeatures: AppTypography.tabularFeatures,
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleCloseButton extends StatelessWidget {
  const _CircleCloseButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceSecondary,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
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
    );
  }
}
