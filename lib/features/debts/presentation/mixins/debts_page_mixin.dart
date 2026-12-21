import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/failure_l10n.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../../core/sharing/pos_share_helper.dart';
import '../../../../core/widgets/app_confirm_dialog.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../cashier/domain/entities/cart_item.dart';
import '../../../cashier/presentation/widgets/receipt_dialog.dart';
import '../../../history/presentation/widgets/history_ledger_widgets.dart';
import '../../../printer/domain/entities/printer_device.dart';
import '../../../printer/presentation/bloc/printer_bloc.dart';
import '../../../settings/domain/entities/app_settings.dart';
import '../../domain/entities/customer.dart';
import '../bloc/debts_bloc.dart';
import '../pages/debts_page.dart';
import '../widgets/debt_dialogs.dart';

/// Action orchestration & modal launchers for [DebtsPage] (zero `setState`).
mixin DebtsPageMixin on State<DebtsPage> {
  bool _isOpeningDetail = false;

  @protected
  void handleDebtsFeedback(BuildContext context, DebtsState state) {
    switch (state.feedbackType) {
      case DebtsFeedbackType.customerAdded:
        AppToast.show(
          context,
          context.l10n.debtsCustomerAdded,
          type: ToastType.success,
        );
      case DebtsFeedbackType.customerUpdated:
        AppToast.show(
          context,
          context.l10n.debtsCustomerUpdated,
          type: ToastType.success,
        );
      case DebtsFeedbackType.customerDeleted:
        AppToast.show(
          context,
          context.l10n.debtsCustomerDeleted,
          type: ToastType.success,
        );
      case DebtsFeedbackType.paidOff:
        AppToast.show(
          context,
          context.l10n.debtsPaidOffSuccess,
          type: ToastType.success,
        );
      case DebtsFeedbackType.paymentRecorded:
        AppToast.show(
          context,
          context.l10n.debtsPaymentRecorded,
          type: ToastType.success,
        );
      case DebtsFeedbackType.error:
        final failure = state.failure;
        if (failure != null) {
          AppToast.show(
            context,
            failure.toLocalizedMessage(context.l10n),
            type: ToastType.error,
          );
        }
      case DebtsFeedbackType.none:
        break;
    }
  }

  @protected
  Future<void> openAddCustomerDialog(BuildContext context) async {
    final (String, String)? result = await showDialog<(String, String)>(
      context: context,
      builder: (_) => const AddCustomerDialog(),
    );
    if (result != null && context.mounted) {
      context.read<DebtsBloc>().add(
            DebtCustomerCreated(name: result.$1, phone: result.$2),
          );
    }
  }

  @protected
  Future<void> openEditCustomerDialog(
    BuildContext context,
    Customer customer,
  ) async {
    final (String, String)? result = await showDialog<(String, String)>(
      context: context,
      builder: (_) => AddCustomerDialog(initialCustomer: customer),
    );
    if (result != null && context.mounted) {
      context.read<DebtsBloc>().add(
            DebtCustomerUpdated(
              id: customer.id,
              name: result.$1,
              phone: result.$2,
            ),
          );
    }
  }

  @protected
  Future<void> confirmDeleteCustomer(
    BuildContext context,
    Customer customer,
  ) async {
    final bool confirmed = await AppConfirmDialog.show(
      context,
      title: context.l10n.debtsDeleteCustomerTitle,
      message:
          '${context.l10n.debtsDeleteCustomerConfirm(customer.name)}\n${context.l10n.commonActionCannotBeUndone}',
      confirmLabel: context.l10n.commonConfirmDelete,
      isDestructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (confirmed && context.mounted) {
      context.read<DebtsBloc>().add(DebtCustomerDeleted(customer.id));
    }
  }

  @protected
  Future<void> openPayDialog(
    BuildContext context, {
    required String title,
    required int maxAmount,
    required void Function(int amount, String note) onConfirm,
    String? helperHint,
  }) async {
    final (int, String)? result = await showDialog<(int, String)>(
      context: context,
      builder: (_) => DebtPaymentDialog(
        title: title,
        maxAmount: maxAmount,
        helperHint: helperHint,
      ),
    );
    if (result != null && context.mounted) {
      onConfirm(result.$1, result.$2);
    }
  }

  @protected
  Future<void> openTransactionDetail(
    BuildContext context, {
    required int transactionId,
    required String customerName,
  }) async {
    if (_isOpeningDetail) return;
    _isOpeningDetail = true;
    try {
      final (
        TransactionRecord? txn,
        List<ReceiptLineItem> items,
        AppSettingsData settings,
      ) = await (
        widget.cashierRepository.getTransactionById(transactionId),
        widget.cashierRepository.getTransactionItems(transactionId),
        widget.settingsRepository.getSettings(),
      ).wait;

      if (txn == null || !context.mounted) return;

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
      );
    } finally {
      _isOpeningDetail = false;
    }
  }

  @protected
  Future<void> openDebtReminderSheet(
    BuildContext context, {
    required Customer customer,
    required List<Debt> unpaidDebts,
    required int totalOutstanding,
  }) async {
    if (_isOpeningDetail || totalOutstanding <= 0) return;
    _isOpeningDetail = true;
    try {
      final AppSettingsData settings =
          await widget.settingsRepository.getSettings();
      if (!context.mounted) return;

      final String message = PosShareHelper.buildDebtReminderMessage(
        l10n: context.l10n,
        customer: customer,
        unpaidDebts: unpaidDebts,
        totalOutstanding: totalOutstanding,
        storeProfile: settings.toStoreProfile(),
      );

      await showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        builder: (_) => DebtReminderSheet(
          customerName: customer.name,
          message: message,
          onShare: widget.onShareReminder,
        ),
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

  @protected
  Future<void> openDebtPaymentReceiptSheet(
    BuildContext context, {
    required Debt debt,
    required DebtPaymentRecord payment,
    required String customerName,
  }) async {
    if (_isOpeningDetail) return;
    _isOpeningDetail = true;
    try {
      final PrinterBloc? printerBloc = _maybeReadPrinterBloc(context);
      final AppSettingsData settings =
          await widget.settingsRepository.getSettings();
      if (!context.mounted) return;

      final DebtPaymentRecord enriched = DebtPaymentRecord(
        id: payment.id,
        debtId: payment.debtId,
        amount: payment.amount,
        note: payment.note,
        createdAt: payment.createdAt,
        customerName: customerName,
      );
      final Widget sheet = DebtPaymentDetailSheet(
        payment: enriched,
        storeProfile: settings.toStoreProfile(),
        remainingDebt: debt.remainingAmount,
        transactionId: debt.transactionId,
        printerBloc: printerBloc,
        onShare: widget.onShareReminder,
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
}
