import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/export/pos_csv_exporter.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../../cashier/domain/entities/cart_item.dart';
import '../../../cashier/domain/repositories/cashier_repository.dart';
import '../../../debts/domain/entities/customer.dart';
import '../../../debts/domain/repositories/debt_repository.dart';
import '../../../settings/domain/repositories/settings_repository.dart';
import '../bloc/history_bloc.dart';
import '../mixins/history_page_mixin.dart';
import '../widgets/history_ledger_widgets.dart';

typedef ClosingReportShareCallback = Future<void> Function({
  required String text,
  required String subject,
  Rect? sharePositionOrigin,
});

/// Transaction & debt-repayment ledger screen with period KPIs and daily
/// cashier closing summary (`Ringkasan Kasir`).
///
/// UI functions & lifecycle live in [HistoryPageMixin] (zero `setState`).
class HistoryPage extends StatefulWidget {
  const HistoryPage({
    required this.cashierRepository,
    required this.debtRepository,
    required this.settingsRepository,
    super.key,
    this.onShareClosingReport,
    this.onShareCsv,
  });

  final CashierRepository cashierRepository;
  final DebtRepository debtRepository;
  final SettingsRepository settingsRepository;
  final ClosingReportShareCallback? onShareClosingReport;
  final CsvShareCallback? onShareCsv;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> with HistoryPageMixin {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        title: Text(
          context.l10n.historyTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.headline,
        ),
        actions: <Widget>[
          ValueListenableBuilder<bool>(
            valueListenable: isExportingCsvNotifier,
            builder: (BuildContext btnCtx, bool isExporting, _) {
              return IconButton(
                tooltip: context.l10n.exportSalesCsvTooltip,
                onPressed: isExporting ? null : () => exportSalesCsv(btnCtx),
                icon: isExporting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(
                        Icons.file_download_outlined,
                        color: AppColors.ink,
                      ),
              );
            },
          ),
          IconButton(
            tooltip: context.l10n.historyClosingTitle,
            onPressed: () {
              unawaited(HapticFeedback.selectionClick());
              openClosingSummarySheet(context);
            },
            icon: const Icon(Icons.assessment_outlined, color: AppColors.ink),
          ),
          IconButton(
            tooltip: context.l10n.commonRefresh,
            onPressed: () {
              unawaited(HapticFeedback.lightImpact());
              context.read<HistoryBloc>().add(const HistoryRefreshed());
            },
            icon: const Icon(Icons.refresh_rounded, color: AppColors.ink),
          ),
          const SizedBox(width: AppSpacing.xxs),
        ],
      ),
      body: BlocListener<HistoryBloc, HistoryState>(
        listenWhen: (HistoryState prev, HistoryState curr) =>
            prev.feedbackNonce != curr.feedbackNonce,
        listener: handleHistoryFeedback,
        child: BlocConsumer<HistoryBloc, HistoryState>(
          listenWhen: (HistoryState prev, HistoryState curr) =>
              prev.filter != curr.filter ||
              prev.startDate != curr.startDate ||
              prev.endDate != curr.endDate,
          listener: (_, _) => resetScroll(),
          builder: (BuildContext context, HistoryState state) {
          final DateTime now = DateTime.now();
          final DateTime today = DateTime(now.year, now.month, now.day);
          final DateTime last7Start = today.subtract(const Duration(days: 6));
          final DateTime last30Start = today.subtract(const Duration(days: 29));

          final String todayStr = AppFormatters.localIsoDate(today);
          final String last7Str = AppFormatters.localIsoDate(last7Start);
          final String last30Str = AppFormatters.localIsoDate(last30Start);

          final DateTime? start = state.startDate;
          final DateTime? end = state.endDate;
          final String? startStr =
              start == null ? null : AppFormatters.localIsoDate(start);
          final String? endStr =
              end == null ? null : AppFormatters.localIsoDate(end);

          final bool isAllPeriod = start == null && end == null;
          final bool isToday = startStr == todayStr && endStr == todayStr;
          final bool isLast7 = startStr == last7Str && endStr == todayStr;
          final bool isLast30 = startStr == last30Str && endStr == todayStr;
          final bool isCustomRange =
              !isAllPeriod && !isToday && !isLast7 && !isLast30;

          final String customRangeLabel = !isCustomRange || start == null
              ? context.l10n.historySelectDateRange
              : (end == null || startStr == endStr
                  ? AppFormatters.date(start)
                  : '${AppFormatters.date(start)} – ${AppFormatters.date(end)}');

          final String bestSellerDisplay =
              state.bestSellerName ?? state.bestSeller ?? '—';
          final List<HistoryLedgerSlot> slots =
              buildGroupedSlots(context, state.visibleEntries);

          Widget? emptyAction;
          if (state.filter != HistoryFeedFilter.all) {
            emptyAction = OutlinedButton(
              onPressed: () {
                unawaited(HapticFeedback.selectionClick());
                context.read<HistoryBloc>().add(
                      const HistoryFilterChanged(HistoryFeedFilter.all),
                    );
              },
              child: Text(context.l10n.historyShowAllEntries),
            );
          } else if (!isAllPeriod) {
            emptyAction = OutlinedButton(
              onPressed: () => applyDatePreset(context),
              child: Text(context.l10n.historyViewAllPeriods),
            );
          }

          return NotificationListener<OverscrollNotification>(
            onNotification: (OverscrollNotification notification) {
              if (notification.overscroll > 0) {
                final HistoryBloc bloc = context.read<HistoryBloc>();
                if (bloc.state.canLoadMore) {
                  bloc.add(const HistoryLoadMoreRequested());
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
                      padding: EdgeInsets.fromLTRB(
                        context.screen.horizontalPadding,
                        AppSpacing.xs,
                        context.screen.horizontalPadding,
                        AppSpacing.md,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  isToday
                                      ? context.l10n.historyRevenueToday
                                      : context.l10n.historyRevenue,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.label,
                                ),
                              ),
                              if (state.transactionCount > 0) ...<Widget>[
                                const SizedBox(width: AppSpacing.xs),
                                AppStatusBadge(
                                  label: context.l10n.historyTransactionCount(
                                    state.transactionCount,
                                  ),
                                  tone: AppBadgeTone.neutral,
                                  compact: true,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 6),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                AppFormatters.currency(state.totalRevenue),
                                maxLines: 1,
                                style: AppTypography.heroAmount.copyWith(
                                  fontSize: context.sp(32),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),

                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: <Widget>[
                                HistoryDatePresetChip(
                                  label: context.l10n.historyPresetToday,
                                  selected: isToday,
                                  onTap: () => applyDatePreset(
                                    context,
                                    startDate: today,
                                    endDate: today,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                HistoryDatePresetChip(
                                  label: context.l10n.historyPreset7Days,
                                  selected: isLast7,
                                  onTap: () => applyDatePreset(
                                    context,
                                    startDate: last7Start,
                                    endDate: today,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                HistoryDatePresetChip(
                                  label: context.l10n.historyPreset30Days,
                                  selected: isLast30,
                                  onTap: () => applyDatePreset(
                                    context,
                                    startDate: last30Start,
                                    endDate: today,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                HistoryDatePresetChip(
                                  label: context.l10n.historyPresetAll,
                                  selected: isAllPeriod,
                                  onTap: () => applyDatePreset(context),
                                ),
                                const SizedBox(width: 6),
                                HistoryDateRangePill(
                                  label: customRangeLabel,
                                  isActive: isCustomRange,
                                  onTap: () => pickDateRange(context, state),
                                  onClear: isCustomRange
                                      ? () => applyDatePreset(context)
                                      : null,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: AppColors.divider,
                          ),
                          const SizedBox(height: AppSpacing.sm),

                          IntrinsicHeight(
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: HistoryEditorialStat(
                                    label: context.l10n.historyRemainingDebt,
                                    value: AppFormatters.currency(
                                      state.remainingDebt,
                                    ),
                                    valueColor: state.remainingDebt > 0
                                        ? AppColors.danger
                                        : AppColors.textPrimary,
                                    scaleValue: true,
                                  ),
                                ),
                                const VerticalDivider(
                                  width: 24,
                                  thickness: 1,
                                  color: AppColors.divider,
                                ),
                                Expanded(
                                  child: HistoryEditorialStat(
                                    label:
                                        context.l10n.historyLargestTransaction,
                                    value: AppFormatters.currency(
                                      state.largestTransaction,
                                    ),
                                    scaleValue: true,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),

                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: AppRadius.mdAll,
                            ),
                            child: Row(
                              children: <Widget>[
                                Container(
                                  width: 30,
                                  height: 30,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primarySoft,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.local_fire_department_rounded,
                                    size: 16,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: <Widget>[
                                      Text(
                                        context.l10n.historyBestSeller,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.label.copyWith(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 1),
                                      Text(
                                        bestSellerDisplay,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.subtitle.copyWith(
                                          fontSize: 13.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (state.bestSellerQty > 0) ...<Widget>[
                                  const SizedBox(width: AppSpacing.xs),
                                  AppStatusBadge(
                                    label: context.l10n.historySoldCount(
                                      state.bestSellerQty,
                                    ),
                                    tone: AppBadgeTone.primary,
                                    compact: true,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),

                          Material(
                            color: AppColors.primarySoft,
                            borderRadius: AppRadius.mdAll,
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () {
                                unawaited(HapticFeedback.selectionClick());
                                openClosingSummarySheet(context);
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: 9,
                                ),
                                child: Row(
                                  children: <Widget>[
                                    Container(
                                      width: 30,
                                      height: 30,
                                      decoration: const BoxDecoration(
                                        color: AppColors.primary,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.point_of_sale_rounded,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: <Widget>[
                                          Text(
                                            context.l10n.historyClosingTitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style:
                                                AppTypography.subtitle.copyWith(
                                              fontSize: 13.5,
                                              color: AppColors.primaryHover,
                                            ),
                                          ),
                                          const SizedBox(height: 1),
                                          Text(
                                            '${context.l10n.historyClosingExpectedCash}: ${AppFormatters.currency(state.expectedCashInDrawer)}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTypography.label.copyWith(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w500,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      size: 18,
                                      color: AppColors.primary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.sm,
                            AppSpacing.md,
                            AppSpacing.xs,
                          ),
                          child: Row(
                            children: <Widget>[
                              for (final (HistoryFeedFilter filter, String label)
                                  in <(HistoryFeedFilter, String)>[
                                (
                                  HistoryFeedFilter.all,
                                  context.l10n.historyFilterAll
                                ),
                                (
                                  HistoryFeedFilter.transaction,
                                  context.l10n.historyFilterPos
                                ),
                                (
                                  HistoryFeedFilter.debtPayment,
                                  context.l10n.historyFilterDebtPayment
                                ),
                              ]) ...<Widget>[
                                HistorySwissFilterPill(
                                  label: label,
                                  selected: state.filter == filter,
                                  onTap: () {
                                    unawaited(HapticFeedback.selectionClick());
                                    context
                                        .read<HistoryBloc>()
                                        .add(HistoryFilterChanged(filter));
                                  },
                                ),
                                const SizedBox(width: AppSpacing.xs),
                              ],
                            ],
                          ),
                        ),
                        SizedBox(
                          height: 2,
                          child: state.isLoading &&
                                  state.visibleEntries.isNotEmpty
                              ? const LinearProgressIndicator(
                                  minHeight: 2,
                                  color: AppColors.primary,
                                  backgroundColor: Colors.transparent,
                                )
                              : null,
                        ),
                      ],
                    ),
                  ),

                  if (state.isLoading && state.visibleEntries.isEmpty)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (state.visibleEntries.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: AppEmptyState(
                        icon: Icons.receipt_long_outlined,
                        message: !isAllPeriod
                            ? context.l10n.historyEmptyPeriod
                            : context.l10n.historyEmptyAll,
                        action: emptyAction,
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.xs,
                        AppSpacing.md,
                        state.isLoadingMore ? AppSpacing.sm : AppSpacing.xl,
                      ),
                      sliver: SliverList.builder(
                        itemCount: slots.length,
                        itemBuilder: (BuildContext context, int index) {
                          final HistoryLedgerSlot slot = slots[index];
                          return switch (slot) {
                            HistoryDayHeaderSlot(
                              :final String label,
                              :final bool isFirstGroup,
                            ) =>
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  AppSpacing.xxs,
                                  isFirstGroup ? AppSpacing.xxs : AppSpacing.md,
                                  AppSpacing.xxs,
                                  AppSpacing.xs,
                                ),
                                child: Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.label.copyWith(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            HistoryEntrySlot(
                              :final HistoryFeedEntry entry,
                              :final bool isFirst,
                              :final bool isLast,
                            ) =>
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  switch (entry) {
                                    HistoryTransactionEntry(
                                      :final TransactionRecord transaction
                                    ) =>
                                      TransactionLedgerRow(
                                        transaction: transaction,
                                        isFirst: isFirst,
                                        isLast: isLast,
                                        onTap: () => openTransactionDetail(
                                          context,
                                          transaction,
                                        ),
                                      ),
                                    HistoryDebtPaymentEntry(
                                      :final DebtPaymentRecord payment
                                    ) =>
                                      DebtPaymentLedgerRow(
                                        payment: payment,
                                        isFirst: isFirst,
                                        isLast: isLast,
                                        onTap: () => openDebtPaymentDetail(
                                          context,
                                          payment,
                                        ),
                                      ),
                                  },
                                  if (!isLast)
                                    const ColoredBox(
                                      color: AppColors.surface,
                                      child: Divider(
                                        height: 1,
                                        thickness: 1,
                                        indent: 66,
                                        color: AppColors.divider,
                                      ),
                                    ),
                                ],
                              ),
                          };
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
          );
        },
        ),
      ),
    );
  }
}
