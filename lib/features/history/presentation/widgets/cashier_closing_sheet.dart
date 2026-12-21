import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/sharing/pos_share_helper.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_sheet_header.dart';
import '../../../../core/widgets/app_summary_row.dart';
import '../../../printer/domain/entities/printer_device.dart';
import '../../../printer/presentation/bloc/printer_bloc.dart';
import '../bloc/history_bloc.dart';
import '../pages/history_page.dart';

/// Action orchestration & controller lifecycle for [CashierClosingSheet].
mixin CashierClosingSheetMixin on State<CashierClosingSheet> {
  @protected
  final TextEditingController actualCashController = TextEditingController();

  @override
  void dispose() {
    actualCashController.dispose();
    super.dispose();
  }

  ClosingReportData _buildReportData({int? actualCashCounted}) {
    final HistoryState s = widget.historyState;
    return ClosingReportData(
      periodLabel: widget.periodLabel,
      generatedAt: DateTime.now(),
      totalRevenue: s.totalRevenue,
      cashRevenue: s.cashRevenue,
      cashCount: s.cashCount,
      qrisRevenue: s.qrisRevenue,
      qrisCount: s.qrisCount,
      debtPaymentsCollected: s.debtPaymentsCollected,
      debtSalesTotal: s.debtSalesTotal,
      debtCount: s.debtCount,
      remainingDebt: s.remainingDebt,
      transactionCount: s.transactionCount,
      bestSeller: s.bestSeller,
      actualCashCounted: actualCashCounted,
    );
  }

  int? _parsedActualCash() {
    final String raw = actualCashController.text.trim();
    if (raw.isEmpty) return null;
    return AppFormatters.parseDigits(raw);
  }

  @protected
  Future<void> handleShare(BuildContext buttonContext) async {
    unawaited(HapticFeedback.lightImpact());
    final ClosingReportData report = _buildReportData(
      actualCashCounted: _parsedActualCash(),
    );
    final String message = PosShareHelper.buildClosingReportMessage(
      l10n: buttonContext.l10n,
      report: report,
      storeProfile: widget.storeProfile,
    );
    final String subject =
        '${buttonContext.l10n.historyClosingTitle} — ${widget.periodLabel}';
    final Rect? shareOrigin =
        PosShareHelper.shareOriginFromContext(buttonContext);

    if (widget.onShare != null) {
      await widget.onShare!(
        text: message,
        subject: subject,
        sharePositionOrigin: shareOrigin,
      );
    } else {
      await PosShareHelper.shareText(
        text: message,
        subject: subject,
        sharePositionOrigin: shareOrigin,
      );
    }
  }

  @protected
  void handlePrint() {
    final PrinterBloc? bloc = widget.printerBloc;
    if (bloc == null) return;
    unawaited(HapticFeedback.lightImpact());
    final ClosingReportData report = _buildReportData(
      actualCashCounted: _parsedActualCash(),
    );
    bloc.add(
      PrinterClosingReportPrintRequested(
        report: report,
        store: widget.storeProfile,
      ),
    );
  }
}

/// Interactive Daily Cash Closing / Z-Report bottom sheet with live physical
/// cash drawer variance check, WhatsApp text sharing, and Bluetooth Z-report print.
class CashierClosingSheet extends StatefulWidget {
  const CashierClosingSheet({
    required this.historyState,
    required this.periodLabel,
    required this.storeProfile,
    super.key,
    this.printerBloc,
    this.onShare,
  });

  final HistoryState historyState;
  final String periodLabel;
  final StoreProfile storeProfile;
  final PrinterBloc? printerBloc;
  final ClosingReportShareCallback? onShare;

  @override
  State<CashierClosingSheet> createState() => _CashierClosingSheetState();
}

class _CashierClosingSheetState extends State<CashierClosingSheet>
    with CashierClosingSheetMixin {
  @override
  Widget build(BuildContext context) {
    final HistoryState s = widget.historyState;
    final double keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return Material(
      color: AppColors.surface,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadius.xl),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xs,
            AppSpacing.lg,
            AppSpacing.lg + keyboardInset,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                AppSheetHeader(
                  title: context.l10n.historyClosingTitle,
                  subtitle:
                      '${widget.periodLabel} · ${context.l10n.historyTransactionCount(s.transactionCount)}',
                ),
                const SizedBox(height: AppSpacing.md),

                // Hero Expected Cash in Drawer card
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.ink,
                    borderRadius: AppRadius.lgAll,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        context.l10n.historyClosingExpectedCash,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.72),
                        ),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          AppFormatters.currency(s.expectedCashInDrawer),
                          maxLines: 1,
                          style: AppTypography.heroAmount.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        context.l10n.historyClosingExpectedCashHint,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Colors.white.withValues(alpha: 0.64),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                Text(
                  context.l10n.historyClosingPaymentBreakdown.toUpperCase(),
                  style: AppTypography.micro,
                ),
                const SizedBox(height: AppSpacing.xs),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: Column(
                    children: <Widget>[
                      AppSummaryRow(
                        label: context.l10n.historyClosingCashSales(s.cashCount),
                        value: AppFormatters.currency(s.cashRevenue),
                      ),
                      const SizedBox(height: 8),
                      AppSummaryRow(
                        label: context.l10n.historyClosingQrisSales(s.qrisCount),
                        value: AppFormatters.currency(s.qrisRevenue),
                      ),
                      const SizedBox(height: 8),
                      AppSummaryRow(
                        label: context.l10n.historyClosingDebtPayments,
                        value: AppFormatters.currency(s.debtPaymentsCollected),
                      ),
                      const Divider(height: 20),
                      AppSummaryRow(
                        label: context.l10n.historyRevenue,
                        value: AppFormatters.currency(s.totalRevenue),
                        isEmphasized: true,
                        valueFontSize: 16,
                      ),
                    ],
                  ),
                ),

                if (s.debtCount > 0 || s.remainingDebt > 0) ...<Widget>[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    context.l10n.historyClosingDebtSection.toUpperCase(),
                    style: AppTypography.micro,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: Column(
                      children: <Widget>[
                        AppSummaryRow(
                          label: context.l10n.historyClosingNewDebtSales(
                            s.debtCount,
                          ),
                          value: AppFormatters.currency(s.debtSalesTotal),
                        ),
                        const SizedBox(height: 8),
                        AppSummaryRow(
                          label: context.l10n.historyRemainingDebt,
                          value: AppFormatters.currency(s.remainingDebt),
                          isEmphasized: s.remainingDebt > 0,
                          valueColor: s.remainingDebt > 0
                              ? AppColors.danger
                              : AppColors.textPrimary,
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: AppSpacing.md),
                Text(
                  context.l10n.historyClosingCashCheckTitle.toUpperCase(),
                  style: AppTypography.micro,
                ),
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  controller: actualCashController,
                  keyboardType: TextInputType.number,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: context.l10n.historyClosingActualCashLabel,
                  ),
                ),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: actualCashController,
                  builder: (_, TextEditingValue val, _) {
                    if (val.text.trim().isEmpty) {
                      return const SizedBox.shrink();
                    }
                    final int counted = AppFormatters.parseDigits(val.text);
                    final int variance = counted - s.expectedCashInDrawer;
                    final (
                      String label,
                      Color bg,
                      Color fg,
                      IconData icon,
                    ) = variance == 0
                        ? (
                            context.l10n.historyClosingVarianceMatch,
                            AppColors.successSoft,
                            AppColors.success,
                            Icons.check_circle_rounded,
                          )
                        : (variance > 0
                            ? (
                                context.l10n.historyClosingVarianceOver(
                                  AppFormatters.currency(variance),
                                ),
                                AppColors.primarySoft,
                                AppColors.primary,
                                Icons.trending_up_rounded,
                              )
                            : (
                                context.l10n.historyClosingVarianceShort(
                                  AppFormatters.currency(variance.abs()),
                                ),
                                AppColors.dangerSoft,
                                AppColors.danger,
                                Icons.warning_amber_rounded,
                              ));

                    return Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: AppRadius.smAll,
                        ),
                        child: Row(
                          children: <Widget>[
                            Icon(icon, size: 17, color: fg),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.tabularDigits.copyWith(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: fg,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.md),

                Row(
                  children: <Widget>[
                    if (widget.printerBloc != null) ...<Widget>[
                      Expanded(
                        child: BlocSelector<PrinterBloc, PrinterState, bool>(
                          selector: (PrinterState p) => p.isPrinting,
                          builder: (BuildContext context, bool isPrinting) {
                            return OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 48),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                              ),
                              onPressed: isPrinting ? null : handlePrint,
                              icon: isPrinting
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.print_outlined, size: 18),
                              label: Text(
                                context.l10n.historyClosingPrint,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                    ],
                    Expanded(
                      child: Builder(
                        builder: (BuildContext btnCtx) {
                          return FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.ink,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 48),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                            ),
                            onPressed: () => handleShare(btnCtx),
                            icon: const Icon(Icons.share_outlined, size: 18),
                            label: Text(
                              context.l10n.historyClosingShare,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
