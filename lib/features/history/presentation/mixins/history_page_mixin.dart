import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/failure_l10n.dart';
import '../../../../core/export/pos_csv_exporter.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/sharing/pos_share_helper.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../cashier/domain/entities/cart_item.dart';
import '../../../cashier/presentation/widgets/receipt_dialog.dart';
import '../../../debts/domain/entities/customer.dart';
import '../../../lan_sync/presentation/widgets/lan_sync_status_widgets.dart';
import '../../../printer/domain/entities/printer_device.dart';
import '../../../printer/presentation/bloc/printer_bloc.dart';
import '../../../settings/domain/entities/app_settings.dart';
import '../bloc/history_bloc.dart';
import '../pages/history_page.dart';
import '../widgets/cashier_closing_sheet.dart';
import '../widgets/history_ledger_widgets.dart';

sealed class HistoryLedgerSlot {
  const HistoryLedgerSlot();
}

final class HistoryDayHeaderSlot extends HistoryLedgerSlot {
  const HistoryDayHeaderSlot({
    required this.label,
    required this.isFirstGroup,
  });

  final String label;
  final bool isFirstGroup;
}

final class HistoryEntrySlot extends HistoryLedgerSlot {
  const HistoryEntrySlot({
    required this.entry,
    required this.isFirst,
    required this.isLast,
  });

  final HistoryFeedEntry entry;
  final bool isFirst;
  final bool isLast;
}

/// View lifecycle, scroll pagination, date presets, and detail/closing sheet
/// openers for [HistoryPage] (zero `setState` calls).
mixin HistoryPageMixin on State<HistoryPage> {
  @protected
  final ScrollController scrollController = ScrollController();
  @protected
  final ValueNotifier<bool> isExportingCsvNotifier = ValueNotifier<bool>(false);

  bool _isOpeningDetail = false;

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
    final HistoryBloc bloc = context.read<HistoryBloc>();
    if (!bloc.state.canLoadMore) return;
    final double threshold = scrollController.position.maxScrollExtent - 240;
    if (scrollController.position.pixels >= threshold) {
      bloc.add(const HistoryLoadMoreRequested());
    }
  }

  @protected
  Future<void> handlePullRefresh(BuildContext context) async {
    final Completer<void> completer = Completer<void>();
    context.read<HistoryBloc>().add(HistoryRefreshed(completer: completer));
    await completer.future.timeout(
      const Duration(seconds: 4),
      onTimeout: () {},
    );
  }

  @protected
  Future<void> pickDateRange(BuildContext context, HistoryState state) async {
    final DateTime now = DateTime.now();
    final DateTimeRange? range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now,
      initialDateRange: state.startDate != null && state.endDate != null
          ? DateTimeRange(start: state.startDate!, end: state.endDate!)
          : DateTimeRange(start: now, end: now),
    );
    if (range != null && context.mounted) {
      context.read<HistoryBloc>().add(
            HistoryDateRangeChanged(
              startDate: range.start,
              endDate: range.end,
            ),
          );
    }
  }

  @protected
  void applyDatePreset(
    BuildContext context, {
    DateTime? startDate,
    DateTime? endDate,
  }) {
    unawaited(HapticFeedback.selectionClick());
    context.read<HistoryBloc>().add(
          HistoryDateRangeChanged(startDate: startDate, endDate: endDate),
        );
  }

  @protected
  Future<void> openTransactionDetail(
    BuildContext context,
    TransactionRecord txn,
  ) async {
    if (_isOpeningDetail) return;
    _isOpeningDetail = true;
    try {
      final Future<List<ReceiptLineItem>> itemsFuture =
          widget.cashierRepository.getTransactionItems(txn.id);
      final Future<AppSettingsData> settingsFuture =
          widget.settingsRepository.getSettings();
      final Future<String?> customerFuture =
          txn.paymentType == PaymentMethodType.debt && txn.customerName == null
              ? widget.debtRepository.getCustomerNameByTransactionId(txn.id)
              : Future<String?>.value(txn.customerName);

      final (
        List<ReceiptLineItem> items,
        AppSettingsData settings,
        String? customerName,
      ) = await (itemsFuture, settingsFuture, customerFuture).wait;

      if (!context.mounted) return;

      final HistoryBloc historyBloc = context.read<HistoryBloc>();
      final bool isReadOnly = LanSyncReader.readIsClientReadOnly(context);
      await ReceiptDialog.show(
        context,
        receipt: ReceiptData(
          transactionId: txn.id,
          createdAt: txn.createdAt,
          total: txn.total,
          payment: txn.payment,
          change: txn.change,
          paymentType: txn.paymentType,
          items: items,
          customerName: customerName,
        ),
        storeProfile: settings.toStoreProfile(),
        title: context.l10n.historyDetailTitle(
          AppFormatters.transactionId(txn.id),
        ),
        isReprint: true,
        onVoidTransaction: isReadOnly
            ? null
            : () {
                final Completer<bool> completer = Completer<bool>();
                historyBloc.add(
                  HistoryTransactionVoidRequested(
                    txn.id,
                    completer: completer,
                  ),
                );
                return completer.future.timeout(
                  const Duration(seconds: 10),
                  onTimeout: () => false,
                );
              },
      );
    } finally {
      _isOpeningDetail = false;
    }
  }

  @protected
  void handleHistoryFeedback(BuildContext context, HistoryState state) {
    switch (state.feedbackType) {
      case HistoryFeedbackType.voided:
        AppToast.show(
          context,
          context.l10n.historyTransactionVoided,
          type: ToastType.success,
        );
      case HistoryFeedbackType.error:
        final failure = state.failure;
        if (failure != null) {
          AppToast.show(
            context,
            failure.toLocalizedMessage(context.l10n),
            type: ToastType.error,
          );
        }
      case HistoryFeedbackType.none:
        break;
    }
  }

  @protected
  Future<void> openDebtPaymentDetail(
    BuildContext context,
    DebtPaymentRecord payment,
  ) async {
    if (_isOpeningDetail) return;
    _isOpeningDetail = true;
    try {
      final PrinterBloc? printerBloc = _maybeReadPrinterBloc(context);
      final AppSettingsData settings =
          await widget.settingsRepository.getSettings();
      if (!context.mounted) return;

      final Widget sheet = DebtPaymentDetailSheet(
        payment: payment,
        storeProfile: settings.toStoreProfile(),
        printerBloc: printerBloc,
      );

      await showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        builder: (_) => printerBloc != null
            ? BlocProvider<PrinterBloc>.value(value: printerBloc, child: sheet)
            : sheet,
      );
    } finally {
      _isOpeningDetail = false;
    }
  }

  PrinterBloc? _maybeReadPrinterBloc(BuildContext context) {
    try {
      return BlocProvider.of<PrinterBloc>(context, listen: false);
    } on Object {
      return null;
    }
  }

  String _resolvePeriodLabel(BuildContext context, HistoryState state) {
    final DateTime? start = state.startDate;
    final DateTime? end = state.endDate;
    if (start == null && end == null) {
      return context.l10n.historyClosingPeriodAll;
    }
    if (start != null) {
      final String startStr = AppFormatters.localIsoDate(start);
      final String? endStr =
          end == null ? null : AppFormatters.localIsoDate(end);
      final String todayStr = AppFormatters.localIsoDate(DateTime.now());
      if (startStr == todayStr && endStr == todayStr) {
        return '${context.l10n.historyPresetToday} (${AppFormatters.date(start)})';
      }
      if (end == null || startStr == endStr) {
        return AppFormatters.date(start);
      }
      return '${AppFormatters.date(start)} – ${AppFormatters.date(end)}';
    }
    return AppFormatters.date(end!);
  }

  @protected
  Future<void> openClosingSummarySheet(BuildContext context) async {
    if (_isOpeningDetail) return;
    _isOpeningDetail = true;
    try {
      final HistoryState state = context.read<HistoryBloc>().state;
      final String periodLabel = _resolvePeriodLabel(context, state);
      final PrinterBloc? printerBloc = _maybeReadPrinterBloc(context);
      final AppSettingsData settings =
          await widget.settingsRepository.getSettings();
      if (!context.mounted) return;

      final Widget sheet = CashierClosingSheet(
        historyState: state,
        periodLabel: periodLabel,
        storeProfile: settings.toStoreProfile(),
        printerBloc: printerBloc,
        onShare: widget.onShareClosingReport,
      );

      await showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        builder: (_) => printerBloc != null
            ? BlocProvider<PrinterBloc>.value(value: printerBloc, child: sheet)
            : sheet,
      );
    } finally {
      _isOpeningDetail = false;
    }
  }

  @protected
  Future<void> exportSalesCsv(BuildContext buttonContext) async {
    if (isExportingCsvNotifier.value) return;
    isExportingCsvNotifier.value = true;
    unawaited(HapticFeedback.lightImpact());

    try {
      final Rect? origin = PosShareHelper.shareOriginFromContext(buttonContext);
      final HistoryState state = context.read<HistoryBloc>().state;
      final DateTime? startDate = state.startDate;
      final DateTime? endDate = state.endDate;

      final bool includeTxns = state.filter != HistoryFeedFilter.debtPayment;
      final bool includePayments =
          state.filter != HistoryFeedFilter.transaction;

      final (
        List<TransactionRecord> transactions,
        List<DebtPaymentRecord> debtPayments,
      ) = await (
        includeTxns
            ? widget.cashierRepository.getTransactionsInRange(
                startDate: startDate,
                endDate: endDate,
              )
            : Future<List<TransactionRecord>>.value(const <TransactionRecord>[]),
        includePayments
            ? widget.debtRepository.getResolvedPaymentsInRange(
                startDate: startDate,
                endDate: endDate,
              )
            : Future<List<DebtPaymentRecord>>.value(const <DebtPaymentRecord>[]),
      ).wait;

      if (!mounted) return;
      if (transactions.isEmpty && debtPayments.isEmpty) {
        AppToast.show(context, context.l10n.exportCsvEmpty);
        return;
      }

      final List<int> txnIds =
          transactions.map((TransactionRecord t) => t.id).toList(growable: false);
      final (
        Map<int, List<ReceiptLineItem>> itemsMap,
        Map<int, String> customerMap,
      ) = await (
        widget.cashierRepository.getTransactionItemsBatch(txnIds),
        widget.cashierRepository.getCustomerNamesByTransactionIds(txnIds),
      ).wait;

      if (!mounted) return;

      final String csv = await PosCsvExporter.buildSalesCsvInIsolate(
        transactions: transactions,
        itemsByTransaction: itemsMap,
        customerByTransaction: customerMap,
        debtPayments: debtPayments,
      );
      if (!mounted) return;
      final String periodSlug = startDate == null && endDate == null
          ? 'semua'
          : (startDate != null && endDate != null
              ? '${AppFormatters.localIsoDate(startDate)}_${AppFormatters.localIsoDate(endDate)}'
              : AppFormatters.localIsoDate(startDate ?? endDate!));
      final String fileName = 'laporan-penjualan-$periodSlug.csv';
      final String subject =
          '${context.l10n.historyTitle} — ${_resolvePeriodLabel(context, state)}';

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

  @protected
  List<HistoryLedgerSlot> buildGroupedSlots(
    BuildContext context,
    List<HistoryFeedEntry> entries,
  ) {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final String todayIso = AppFormatters.localIsoDate(today);
    final String yesterdayIso = AppFormatters.localIsoDate(
      today.subtract(const Duration(days: 1)),
    );

    final List<HistoryLedgerSlot> slots = <HistoryLedgerSlot>[];
    String? currentDayIso;

    for (int i = 0; i < entries.length; i++) {
      final HistoryFeedEntry entry = entries[i];
      final String dayIso = AppFormatters.localIsoDate(entry.createdAt);
      final String? nextDayIso = i + 1 < entries.length
          ? AppFormatters.localIsoDate(entries[i + 1].createdAt)
          : null;

      final bool isFirstInDay = dayIso != currentDayIso;
      final bool isLastInDay = dayIso != nextDayIso;

      if (isFirstInDay) {
        currentDayIso = dayIso;
        final String dayLabel = dayIso == todayIso
            ? context.l10n.historyPresetToday
            : (dayIso == yesterdayIso
                ? context.l10n.historyYesterday
                : AppFormatters.date(entry.createdAt));
        slots.add(HistoryDayHeaderSlot(label: dayLabel, isFirstGroup: i == 0));
      }

      slots.add(
        HistoryEntrySlot(
          entry: entry,
          isFirst: isFirstInDay,
          isLast: isLastInDay,
        ),
      );
    }
    return slots;
  }
}
