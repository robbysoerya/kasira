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
import '../../../../core/widgets/app_status_badge.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../domain/entities/customer.dart';
import '../bloc/debts_bloc.dart';

enum DetailDebtFilter { all, unpaid, paid }

/// Scroll pagination, pull-to-refresh, and filter reset logic for [CustomerListPane].
mixin CustomerListPaneMixin on State<CustomerListPane> {
  @protected
  final ScrollController scrollController = ScrollController();
  @protected
  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    scrollController.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant CustomerListPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.searchQuery != widget.state.searchQuery ||
        oldWidget.state.filter != widget.state.filter) {
      _resetScroll();
    }
  }

  @override
  void dispose() {
    scrollController
      ..removeListener(_onScroll)
      ..dispose();
    searchController.dispose();
    super.dispose();
  }

  void _resetScroll() {
    if (scrollController.hasClients && scrollController.offset > 0) {
      scrollController.jumpTo(0);
    }
  }

  void _onScroll() {
    if (!scrollController.hasClients) return;
    final DebtsBloc bloc = context.read<DebtsBloc>();
    if (!bloc.state.canLoadMore) return;
    final double threshold = scrollController.position.maxScrollExtent - 240;
    if (scrollController.position.pixels >= threshold) {
      bloc.add(const DebtsLoadMoreRequested());
    }
  }

  @protected
  Future<void> handlePullRefresh(BuildContext context) async {
    final Completer<void> completer = Completer<void>();
    context.read<DebtsBloc>().add(DebtsRefreshed(completer: completer));
    await completer.future.timeout(
      const Duration(seconds: 4),
      onTimeout: () {},
    );
  }

  @protected
  void clearFilters(BuildContext context) {
    unawaited(HapticFeedback.selectionClick());
    searchController.clear();
    final DebtsBloc bloc = context.read<DebtsBloc>();
    if (widget.state.searchQuery.isNotEmpty) {
      bloc.add(const DebtsSearchChanged(''));
    }
    if (widget.state.filter != CustomerDebtFilter.all) {
      bloc.add(const DebtsFilterChanged(CustomerDebtFilter.all));
    }
  }

  @protected
  Color severityColor(DebtAgeSeverity severity) {
    return switch (severity) {
      DebtAgeSeverity.danger => AppColors.danger,
      DebtAgeSeverity.warning => AppColors.warning,
      DebtAgeSeverity.safe => AppColors.textPrimary,
    };
  }
}

class CustomerListPane extends StatefulWidget {
  const CustomerListPane({
    required this.state,
    required this.onAddCustomer,
    super.key,
  });

  final DebtsState state;
  final VoidCallback onAddCustomer;

  @override
  State<CustomerListPane> createState() => _CustomerListPaneState();
}

class _CustomerListPaneState extends State<CustomerListPane>
    with CustomerListPaneMixin {
  @override
  Widget build(BuildContext context) {
    final DebtsState state = widget.state;
    final List<CustomerWithDebtSummary> list = state.filteredCustomers;
    final int totalReceivables = state.resolvedTotalReceivables;
    final int activeDebtCustomers = state.resolvedActiveDebtCustomers;
    final bool hasActiveFilter =
        state.searchQuery.isNotEmpty || state.filter != CustomerDebtFilter.all;

    return Material(
      color: AppColors.background,
      child: NotificationListener<OverscrollNotification>(
        onNotification: (OverscrollNotification notification) {
          if (notification.overscroll > 0) {
            final DebtsBloc bloc = context.read<DebtsBloc>();
            if (bloc.state.canLoadMore) {
              bloc.add(const DebtsLoadMoreRequested());
            }
          }
          return false;
        },
        child: RefreshIndicator(
          onRefresh: () => handlePullRefresh(context),
          color: AppColors.primary,
          child: CustomScrollView(
            controller: scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: <Widget>[
              SliverToBoxAdapter(
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(
                      bottom: BorderSide(color: AppColors.divider),
                    ),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        context.screen.horizontalPadding,
                        AppSpacing.md,
                        context.screen.horizontalPadding,
                        AppSpacing.sm,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  context.l10n.debtsTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.headline,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Tooltip(
                                message: context.l10n.debtsAddCustomer,
                                child: Material(
                                  color: AppColors.primarySoft,
                                  shape: const StadiumBorder(),
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    onTap: () {
                                      unawaited(HapticFeedback.selectionClick());
                                      widget.onAddCustomer();
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: <Widget>[
                                          const Icon(
                                            Icons.add_rounded,
                                            size: 16,
                                            color: AppColors.primary,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            context.l10n.commonAdd,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (totalReceivables > 0) ...<Widget>[
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    context.l10n.historyRemainingDebt,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.label,
                                  ),
                                ),
                                if (activeDebtCustomers > 0) ...<Widget>[
                                  const SizedBox(width: AppSpacing.xs),
                                  Text(
                                    context.l10n
                                        .debtsActiveCount(activeDebtCustomers),
                                    style: AppTypography.label.copyWith(
                                      color: AppColors.danger,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  AppFormatters.currency(totalReceivables),
                                  maxLines: 1,
                                  style: AppTypography.displayAmount.copyWith(
                                    color: AppColors.danger,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.sm),
                          AppSearchField(
                            controller: searchController,
                            hintText: context.l10n.debtsSearchCustomerHint,
                            onChanged: (String v) => context
                                .read<DebtsBloc>()
                                .add(DebtsSearchChanged(v)),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: <Widget>[
                                for (final (
                                  CustomerDebtFilter filter,
                                  String label,
                                ) in <(CustomerDebtFilter, String)>[
                                  (
                                    CustomerDebtFilter.all,
                                    context.l10n.debtsFilterAll,
                                  ),
                                  (
                                    CustomerDebtFilter.active,
                                    context.l10n.debtsFilterActive,
                                  ),
                                  (
                                    CustomerDebtFilter.paid,
                                    context.l10n.debtsFilterPaid,
                                  ),
                                ]) ...<Widget>[
                                  _SwissPill(
                                    label: label,
                                    selected: state.filter == filter,
                                    onTap: () {
                                      unawaited(HapticFeedback.selectionClick());
                                      context
                                          .read<DebtsBloc>()
                                          .add(DebtsFilterChanged(filter));
                                    },
                                  ),
                                  const SizedBox(width: 6),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              SliverToBoxAdapter(
                child: SizedBox(
                  height: 2,
                  child: state.isLoading && list.isNotEmpty
                      ? const LinearProgressIndicator(
                          minHeight: 2,
                          color: AppColors.primary,
                          backgroundColor: Colors.transparent,
                        )
                      : null,
                ),
              ),

              if (state.isLoading && list.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (list.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: AppEmptyState(
                    icon: Icons.people_outline_rounded,
                    message: hasActiveFilter
                        ? context.l10n.debtsCustomerNotFound
                        : context.l10n.debtsNoCustomers,
                    action: hasActiveFilter
                        ? OutlinedButton(
                            onPressed: () => clearFilters(context),
                            child: Text(context.l10n.debtsClearFilter),
                          )
                        : FilledButton.icon(
                            onPressed: widget.onAddCustomer,
                            icon:
                                const Icon(Icons.person_add_outlined, size: 18),
                            label: Text(context.l10n.debtsAddCustomer),
                          ),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    state.isLoadingMore ? AppSpacing.sm : AppSpacing.xl,
                  ),
                  sliver: SliverList.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const ColoredBox(
                      color: AppColors.surface,
                      child: Divider(
                        height: 1,
                        thickness: 1,
                        indent: 68,
                        color: AppColors.divider,
                      ),
                    ),
                    itemBuilder: (BuildContext context, int index) {
                      final CustomerWithDebtSummary item = list[index];
                      final bool isFirst = index == 0;
                      final bool isLast = index == list.length - 1;
                      final bool selected =
                          state.selectedCustomer?.id == item.customer.id;
                      final bool hasDebt = item.outstandingAmount > 0;
                      final Color amountColor = hasDebt
                          ? severityColor(item.severity)
                          : AppColors.success;

                      final List<String> subtitleParts = <String>[
                        if (item.customer.phone.isNotEmpty) item.customer.phone,
                        if (hasDebt && item.unpaidDebtCount > 0)
                          context.l10n.debtsBillCount(item.unpaidDebtCount),
                        if (hasDebt && item.oldestUnpaidDays > 7)
                          context.l10n
                              .debtsAgeShortDays(item.oldestUnpaidDays),
                      ];
                      final String subtitleText = subtitleParts.isEmpty
                          ? '—'
                          : subtitleParts.join(' · ');

                      final BorderRadius radius = BorderRadius.vertical(
                        top: isFirst
                            ? const Radius.circular(AppRadius.lg)
                            : Radius.zero,
                        bottom: isLast
                            ? const Radius.circular(AppRadius.lg)
                            : Radius.zero,
                      );

                      return Material(
                        color:
                            selected ? AppColors.primarySoft : AppColors.surface,
                        borderRadius: radius,
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () {
                            unawaited(HapticFeedback.selectionClick());
                            context
                                .read<DebtsBloc>()
                                .add(DebtCustomerSelected(item.customer));
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: 13,
                            ),
                            child: Row(
                              children: <Widget>[
                                AppProductAvatar(
                                  name: item.customer.name,
                                  seed: item.customer.id,
                                  size: 40,
                                  borderRadius: 999,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  flex: 3,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        item.customer.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.subtitle.copyWith(
                                          fontSize: 14.5,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        subtitleText,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.label.copyWith(
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Flexible(
                                  flex: 2,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: <Widget>[
                                      if (hasDebt) ...<Widget>[
                                        Container(
                                          width: 7,
                                          height: 7,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: amountColor,
                                          ),
                                        ),
                                        const SizedBox(width: 5),
                                      ],
                                      Flexible(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerRight,
                                          child: Text(
                                            hasDebt
                                                ? AppFormatters.currency(
                                                    item.outstandingAmount,
                                                  )
                                                : context.l10n.debtsStatusPaid,
                                            maxLines: 1,
                                            style: AppTypography.tabularDigits
                                                .copyWith(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: amountColor,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        size: 18,
                                        color: AppColors.textTertiary,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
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
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Filter notifier & clipboard helper for [DebtDetailPane].
mixin DebtDetailPaneMixin on State<DebtDetailPane> {
  @protected
  final ValueNotifier<DetailDebtFilter> detailFilterNotifier =
      ValueNotifier<DetailDebtFilter>(DetailDebtFilter.all);

  @override
  void didUpdateWidget(covariant DebtDetailPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.selectedCustomer?.id !=
        widget.state.selectedCustomer?.id) {
      detailFilterNotifier.value = DetailDebtFilter.all;
    }
  }

  @override
  void dispose() {
    detailFilterNotifier.dispose();
    super.dispose();
  }

  @protected
  Future<void> copyPhone(BuildContext context, String phone) async {
    await HapticFeedback.selectionClick();
    await Clipboard.setData(ClipboardData(text: phone));
    if (context.mounted) {
      AppToast.show(
        context,
        context.l10n.debtsPhoneCopied,
        type: ToastType.success,
      );
    }
  }
}

enum _CustomerMenuAction { edit, delete }

class DebtDetailPane extends StatefulWidget {
  const DebtDetailPane({
    required this.state,
    required this.showBackButton,
    required this.onBack,
    required this.onPayTotal,
    required this.onRemind,
    required this.onPaySingle,
    required this.onViewTransaction,
    super.key,
    this.onViewPaymentReceipt,
    this.onEditCustomer,
    this.onDeleteCustomer,
  });

  final DebtsState state;
  final bool showBackButton;
  final VoidCallback onBack;
  final VoidCallback onPayTotal;
  final VoidCallback onRemind;
  final ValueChanged<Debt> onPaySingle;
  final ValueChanged<Debt> onViewTransaction;
  final void Function(Debt debt, DebtPaymentRecord payment)?
      onViewPaymentReceipt;
  final VoidCallback? onEditCustomer;
  final VoidCallback? onDeleteCustomer;

  @override
  State<DebtDetailPane> createState() => _DebtDetailPaneState();
}

class _DebtDetailPaneState extends State<DebtDetailPane>
    with DebtDetailPaneMixin {
  @override
  Widget build(BuildContext context) {
    final DebtsState state = widget.state;
    final Customer? customer = state.selectedCustomer;
    if (customer == null) {
      return AppEmptyState(
        icon: Icons.account_balance_wallet_outlined,
        message: context.l10n.debtsSelectCustomerPrompt,
      );
    }

    final int outstanding = state.selectedOutstanding;
    final List<Debt> unpaidList = state.selectedCustomerDebts
        .where((Debt d) => d.status != DebtStatus.paid)
        .toList(growable: false);
    final List<Debt> paidList = state.selectedCustomerDebts
        .where((Debt d) => d.status == DebtStatus.paid)
        .toList(growable: false);
    final List<Debt> sortedDebts = <Debt>[...unpaidList, ...paidList];
    final bool showDetailFilters =
        unpaidList.isNotEmpty && paidList.isNotEmpty;

    return Column(
      children: <Widget>[
        Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(bottom: BorderSide(color: AppColors.divider)),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xs,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: Row(
                children: <Widget>[
                  if (widget.showBackButton)
                    IconButton(
                      onPressed: widget.onBack,
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: AppColors.ink,
                      ),
                    )
                  else
                    const SizedBox(width: AppSpacing.xs),
                  AppProductAvatar(
                    name: customer.name,
                    seed: customer.id,
                    size: 38,
                    borderRadius: 999,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          customer.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.headline.copyWith(fontSize: 18),
                        ),
                        if (customer.phone.isNotEmpty)
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(4),
                              onTap: () => copyPhone(context, customer.phone),
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 2),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Flexible(
                                      child: Text(
                                        customer.phone,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.label.copyWith(
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.copy_rounded,
                                      size: 13,
                                      color: AppColors.textTertiary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (!state.isLoadingDetail && outstanding <= 0) ...<Widget>[
                    const SizedBox(width: 8),
                    AppStatusBadge(
                      icon: Icons.check_circle_rounded,
                      label: context.l10n.debtsAllPaid,
                      tone: AppBadgeTone.success,
                    ),
                  ],
                  if (widget.onEditCustomer != null ||
                      widget.onDeleteCustomer != null)
                    PopupMenuButton<_CustomerMenuAction>(
                      padding: EdgeInsets.zero,
                      icon: const Icon(
                        Icons.more_vert_rounded,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                      onSelected: (_CustomerMenuAction action) {
                        switch (action) {
                          case _CustomerMenuAction.edit:
                            widget.onEditCustomer?.call();
                          case _CustomerMenuAction.delete:
                            widget.onDeleteCustomer?.call();
                        }
                      },
                      itemBuilder: (BuildContext context) =>
                          <PopupMenuEntry<_CustomerMenuAction>>[
                        if (widget.onEditCustomer != null)
                          PopupMenuItem<_CustomerMenuAction>(
                            value: _CustomerMenuAction.edit,
                            child: Row(
                              children: <Widget>[
                                const Icon(Icons.edit_outlined, size: 18),
                                const SizedBox(width: 10),
                                Text(context.l10n.commonEdit),
                              ],
                            ),
                          ),
                        if (widget.onDeleteCustomer != null)
                          PopupMenuItem<_CustomerMenuAction>(
                            value: _CustomerMenuAction.delete,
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
                                  style: const TextStyle(
                                    color: AppColors.danger,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),

        Expanded(
          child: state.isLoadingDetail
              ? const Center(child: CircularProgressIndicator())
              : ValueListenableBuilder<DetailDebtFilter>(
                  valueListenable: detailFilterNotifier,
                  builder: (
                    BuildContext context,
                    DetailDebtFilter activeDetailFilter,
                    _,
                  ) {
                    final List<Debt> visibleDebts = switch (activeDetailFilter) {
                      DetailDebtFilter.all => sortedDebts,
                      DetailDebtFilter.unpaid => unpaidList,
                      DetailDebtFilter.paid => paidList,
                    };

                    return CustomScrollView(
                      slivers: <Widget>[
                        if (outstanding > 0)
                          SliverToBoxAdapter(
                            child: Container(
                              decoration: const BoxDecoration(
                                color: AppColors.surface,
                                border: Border(
                                  bottom: BorderSide(color: AppColors.divider),
                                ),
                              ),
                              padding: const EdgeInsets.all(AppSpacing.md),
                              child: LayoutBuilder(
                                builder: (_, BoxConstraints constraints) {
                                  final Widget amountBlock = Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        context.l10n.debtsRemaining,
                                        style: AppTypography.label,
                                      ),
                                      const SizedBox(height: 2),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          AppFormatters.currency(outstanding),
                                          style: AppTypography.displayAmount
                                              .copyWith(
                                            color: AppColors.danger,
                                          ),
                                        ),
                                      ),
                                    ],
                                  );

                                  final Widget remindButton =
                                      FilledButton.tonalIcon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.primarySoft,
                                      foregroundColor: AppColors.primary,
                                      minimumSize: const Size(0, 44),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                      ),
                                      shape: const StadiumBorder(),
                                    ),
                                    onPressed: state.isSubmitting
                                        ? null
                                        : () {
                                            unawaited(
                                              HapticFeedback.selectionClick(),
                                            );
                                            widget.onRemind();
                                          },
                                    icon: const Icon(
                                      Icons.share_outlined,
                                      size: 17,
                                    ),
                                    label: Text(
                                      context.l10n.debtsRemindButton,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );

                                  final Widget payButton = FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.ink,
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size(0, 44),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                      ),
                                      shape: const StadiumBorder(),
                                    ),
                                    onPressed: state.isSubmitting
                                        ? null
                                        : () {
                                            unawaited(
                                              HapticFeedback.lightImpact(),
                                            );
                                            widget.onPayTotal();
                                          },
                                    icon: state.isSubmitting
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.payments_outlined,
                                            size: 17,
                                          ),
                                    label: Text(
                                      context.l10n.debtsPayAllButton,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );

                                  if (constraints.maxWidth < 480) {
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: <Widget>[
                                        amountBlock,
                                        const SizedBox(height: AppSpacing.sm),
                                        Row(
                                          children: <Widget>[
                                            Expanded(child: remindButton),
                                            const SizedBox(
                                              width: AppSpacing.xs,
                                            ),
                                            Expanded(child: payButton),
                                          ],
                                        ),
                                      ],
                                    );
                                  }

                                  return Row(
                                    children: <Widget>[
                                      Expanded(child: amountBlock),
                                      const SizedBox(width: AppSpacing.sm),
                                      remindButton,
                                      const SizedBox(width: AppSpacing.xs),
                                      payButton,
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                        if (showDetailFilters)
                          SliverToBoxAdapter(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.md,
                                AppSpacing.sm,
                                AppSpacing.md,
                                0,
                              ),
                              child: Row(
                                children: <Widget>[
                                  _SwissPill(
                                    label: context.l10n.debtsFilterAll,
                                    selected: activeDetailFilter ==
                                        DetailDebtFilter.all,
                                    onTap: () {
                                      unawaited(HapticFeedback.selectionClick());
                                      detailFilterNotifier.value =
                                          DetailDebtFilter.all;
                                    },
                                  ),
                                  const SizedBox(width: 6),
                                  _SwissPill(
                                    label: context.l10n.debtsDetailFilterUnpaid(
                                      unpaidList.length,
                                    ),
                                    selected: activeDetailFilter ==
                                        DetailDebtFilter.unpaid,
                                    onTap: () {
                                      unawaited(HapticFeedback.selectionClick());
                                      detailFilterNotifier.value =
                                          DetailDebtFilter.unpaid;
                                    },
                                  ),
                                  const SizedBox(width: 6),
                                  _SwissPill(
                                    label: context.l10n.debtsDetailFilterPaid(
                                      paidList.length,
                                    ),
                                    selected: activeDetailFilter ==
                                        DetailDebtFilter.paid,
                                    onTap: () {
                                      unawaited(HapticFeedback.selectionClick());
                                      detailFilterNotifier.value =
                                          DetailDebtFilter.paid;
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        if (visibleDebts.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: AppEmptyState(
                              icon: Icons.check_circle_outline_rounded,
                              message: context.l10n.debtsNoDebts,
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.md,
                              AppSpacing.md,
                              AppSpacing.md,
                              AppSpacing.xl,
                            ),
                            sliver: SliverList.separated(
                              itemCount: visibleDebts.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: AppSpacing.sm),
                              itemBuilder: (BuildContext context, int index) {
                                final Debt debt = visibleDebts[index];
                                return _DebtCard(
                                  debt: debt,
                                  isSubmitting: state.isSubmitting,
                                  onPay: () => widget.onPaySingle(debt),
                                  onViewTxn: () =>
                                      widget.onViewTransaction(debt),
                                  onViewPaymentReceipt:
                                      widget.onViewPaymentReceipt == null
                                          ? null
                                          : (DebtPaymentRecord payment) =>
                                              widget.onViewPaymentReceipt!(
                                                debt,
                                                payment,
                                              ),
                                );
                              },
                            ),
                          ),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _SwissPill extends StatelessWidget {
  const _SwissPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.ink : AppColors.surfaceSecondary,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Text(
            label,
            maxLines: 1,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _DebtCard extends StatelessWidget {
  const _DebtCard({
    required this.debt,
    required this.isSubmitting,
    required this.onPay,
    required this.onViewTxn,
    this.onViewPaymentReceipt,
  });

  final Debt debt;
  final bool isSubmitting;
  final VoidCallback onPay;
  final VoidCallback onViewTxn;
  final ValueChanged<DebtPaymentRecord>? onViewPaymentReceipt;

  @override
  Widget build(BuildContext context) {
    final bool isPaid = debt.status == DebtStatus.paid;
    final int days = debt.ageInDays();
    final String ageLabel = days == 0
        ? context.l10n.debtsAgeToday
        : (days == 1
            ? context.l10n.debtsAgeOneDay
            : context.l10n.debtsAgeDays(days));
    final Color barColor = switch (debt.ageSeverity()) {
      DebtAgeSeverity.danger => AppColors.danger,
      DebtAgeSeverity.warning => AppColors.warning,
      DebtAgeSeverity.safe => AppColors.success,
    };
    final String statusLabel = switch (debt.status) {
      DebtStatus.paid => context.l10n.debtsStatusPaid,
      DebtStatus.partial => context.l10n.debtsStatusPartial,
      DebtStatus.pending => context.l10n.debtsStatusPending,
    };
    final AppBadgeTone statusTone = switch (debt.status) {
      DebtStatus.paid => AppBadgeTone.success,
      DebtStatus.partial => AppBadgeTone.warning,
      DebtStatus.pending => AppBadgeTone.danger,
    };

    return Material(
      color: AppColors.surface,
      borderRadius: AppRadius.lgAll,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        AppFormatters.dateTime(debt.createdAt),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.subtitle.copyWith(fontSize: 14),
                      ),
                      const SizedBox(height: 2),
                      InkWell(
                        borderRadius: BorderRadius.circular(4),
                        onTap: onViewTxn,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Flexible(
                              child: Text(
                                context.l10n.debtsTransactionLink(
                                  AppFormatters.transactionId(
                                    debt.transactionId,
                                  ),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.label.copyWith(
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(
                              Icons.open_in_new_rounded,
                              size: 13,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AppStatusBadge(
                  label: statusLabel,
                  tone: statusTone,
                  showDot: true,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: AppRadius.mdAll,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: _DebtStat(
                      label: context.l10n.cashierTotalDebt,
                      value: AppFormatters.currency(debt.amount),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _DebtStat(
                      label: context.l10n.debtsAlreadyPaid,
                      value: AppFormatters.currency(debt.paidAmount),
                      color: AppColors.success,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _DebtStat(
                      label: context.l10n.debtsRemaining,
                      value: AppFormatters.currency(debt.remainingAmount),
                      color: debt.remainingAmount > 0
                          ? AppColors.danger
                          : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            if (!isPaid) ...<Widget>[
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Text(ageLabel, style: AppTypography.label),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: AppRadius.pillAll,
                      child: LinearProgressIndicator(
                        value: debt.ageProgress(),
                        minHeight: 4,
                        backgroundColor: AppColors.surfaceSecondary,
                        color: barColor,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (debt.payments.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              const Divider(height: 1, color: AppColors.divider),
              const SizedBox(height: AppSpacing.xs),
              Text(
                context.l10n.debtsPaymentHistoryHeader(debt.payments.length),
                style: AppTypography.label.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              for (final DebtPaymentRecord p in debt.payments)
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: AppRadius.smAll,
                    onTap: onViewPaymentReceipt == null
                        ? null
                        : () {
                            unawaited(HapticFeedback.selectionClick());
                            onViewPaymentReceipt!(p);
                          },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 5,
                        horizontal: 2,
                      ),
                      child: Row(
                        children: <Widget>[
                          const Icon(
                            Icons.check_circle_rounded,
                            size: 14,
                            color: AppColors.success,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 3,
                            child: Text(
                              '${AppFormatters.date(p.createdAt)}${p.note.isNotEmpty ? ' · ${p.note}' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.label.copyWith(
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            flex: 2,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                '+${AppFormatters.currency(p.amount)}',
                                maxLines: 1,
                                style: AppTypography.tabularDigits.copyWith(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.success,
                                ),
                              ),
                            ),
                          ),
                          if (onViewPaymentReceipt != null) ...<Widget>[
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.receipt_long_outlined,
                              size: 15,
                              color: AppColors.primary,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
            ],
            if (!isPaid) ...<Widget>[
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    backgroundColor: AppColors.primarySoft,
                    foregroundColor: AppColors.primary,
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  onPressed: isSubmitting
                      ? null
                      : () {
                          unawaited(HapticFeedback.selectionClick());
                          onPay();
                        },
                  icon: const Icon(Icons.payments_outlined, size: 16),
                  label: Text(context.l10n.debtsPaySingleButton),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DebtStat extends StatelessWidget {
  const _DebtStat({
    required this.label,
    required this.value,
    this.color,
  });

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.label.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: AppTypography.tabularDigits.copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: color ?? AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
