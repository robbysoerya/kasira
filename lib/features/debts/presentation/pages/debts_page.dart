import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../cashier/domain/repositories/cashier_repository.dart';
import '../../../lan_sync/presentation/widgets/lan_sync_status_widgets.dart';
import '../../../settings/domain/repositories/settings_repository.dart';
import '../../domain/entities/customer.dart';
import '../bloc/debts_bloc.dart';
import '../mixins/debts_page_mixin.dart';
import '../widgets/debt_panes.dart';

typedef DebtReminderShareCallback = Future<void> Function({
  required String text,
  required String subject,
  Rect? sharePositionOrigin,
});

/// Customer receivables screen supporting Tablet split-pane and Phone master/detail.
///
/// Action handlers & modal launchers live in [DebtsPageMixin] (zero `setState`).
class DebtsPage extends StatefulWidget {
  const DebtsPage({
    required this.cashierRepository,
    required this.settingsRepository,
    super.key,
    this.onShareReminder,
  });

  final CashierRepository cashierRepository;
  final SettingsRepository settingsRepository;
  final DebtReminderShareCallback? onShareReminder;

  @override
  State<DebtsPage> createState() => _DebtsPageState();
}

class _DebtsPageState extends State<DebtsPage> with DebtsPageMixin {
  @override
  Widget build(BuildContext context) {
    final bool isSplit = context.isExpanded;
    final bool isReadOnly = LanSyncReader.watchIsClientReadOnly(context);

    return BlocListener<DebtsBloc, DebtsState>(
      listenWhen: (DebtsState prev, DebtsState curr) =>
          prev.feedbackNonce != curr.feedbackNonce,
      listener: handleDebtsFeedback,
      child: BlocBuilder<DebtsBloc, DebtsState>(
        builder: (BuildContext context, DebtsState state) {
          final Widget customerPane = CustomerListPane(
            state: state,
            onAddCustomer: () => openAddCustomerDialog(context),
          );

          final Widget detailPane = DebtDetailPane(
            state: state,
            showBackButton: !isSplit,
            onBack: () =>
                context.read<DebtsBloc>().add(const DebtCustomerSelected(null)),
            onPayTotal: () => openPayDialog(
              context,
              title: context.l10n.debtsPayTotalTitle,
              maxAmount: state.selectedOutstanding,
              helperHint: context.l10n.debtsFifoHint,
              onConfirm: (int amount, String note) =>
                  context.read<DebtsBloc>().add(
                        DebtBulkFifoPaymentSubmitted(
                          amount: amount,
                          note: note,
                        ),
                      ),
            ),
            onRemind: () {
              final Customer? customer = state.selectedCustomer;
              if (customer == null) return;
              openDebtReminderSheet(
                context,
                customer: customer,
                unpaidDebts: state.unpaidDebts,
                totalOutstanding: state.selectedOutstanding,
              );
            },
            onPaySingle: (Debt debt) => openPayDialog(
              context,
              title: context.l10n.debtsPaySingleButton,
              maxAmount: debt.remainingAmount,
              onConfirm: (int amount, String note) =>
                  context.read<DebtsBloc>().add(
                        DebtSinglePaymentSubmitted(
                          debt: debt,
                          amount: amount,
                          note: note,
                        ),
                      ),
            ),
            onViewTransaction: (Debt debt) => openTransactionDetail(
              context,
              transactionId: debt.transactionId,
              customerName: state.selectedCustomer?.name ?? '',
            ),
            onViewPaymentReceipt: (Debt debt, DebtPaymentRecord payment) =>
                openDebtPaymentReceiptSheet(
              context,
              debt: debt,
              payment: payment,
              customerName: state.selectedCustomer?.name ?? '',
            ),
            onEditCustomer: isReadOnly || state.selectedCustomer == null
                ? null
                : () => openEditCustomerDialog(
                      context,
                      state.selectedCustomer!,
                    ),
            onDeleteCustomer: isReadOnly || state.selectedCustomer == null
                ? null
                : () => confirmDeleteCustomer(
                      context,
                      state.selectedCustomer!,
                    ),
          );

          if (isSplit) {
            return Scaffold(
              backgroundColor: AppColors.background,
              body: Row(
                children: <Widget>[
                  SizedBox(
                    width: context.screen.splitMasterWidth,
                    child: customerPane,
                  ),
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: AppColors.divider,
                  ),
                  Expanded(child: detailPane),
                ],
              ),
            );
          }

          return PopScope(
            canPop: state.selectedCustomer == null,
            onPopInvokedWithResult: (bool didPop, _) {
              if (!didPop && state.selectedCustomer != null) {
                context
                    .read<DebtsBloc>()
                    .add(const DebtCustomerSelected(null));
              }
            },
            child: Scaffold(
              backgroundColor: AppColors.background,
              body: state.selectedCustomer == null ? customerPane : detailPane,
            ),
          );
        },
      ),
    );
  }
}
