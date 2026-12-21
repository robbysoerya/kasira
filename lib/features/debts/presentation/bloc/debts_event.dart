part of 'debts_bloc.dart';

sealed class DebtsEvent extends Equatable {
  const DebtsEvent();

  @override
  List<Object?> get props => <Object?>[];
}

final class DebtsStarted extends DebtsEvent {
  const DebtsStarted();
}

final class DebtsSearchChanged extends DebtsEvent {
  const DebtsSearchChanged(this.query);

  final String query;

  @override
  List<Object?> get props => <Object?>[query];
}

final class DebtsFilterChanged extends DebtsEvent {
  const DebtsFilterChanged(this.filter);

  final CustomerDebtFilter filter;

  @override
  List<Object?> get props => <Object?>[filter];
}

final class DebtsRefreshed extends DebtsEvent {
  const DebtsRefreshed({this.completer});

  final Completer<void>? completer;

  @override
  List<Object?> get props => <Object?>[];
}

final class DebtsLoadMoreRequested extends DebtsEvent {
  const DebtsLoadMoreRequested();
}

final class DebtCustomerSelected extends DebtsEvent {
  const DebtCustomerSelected(this.customer);

  final Customer? customer;

  @override
  List<Object?> get props => <Object?>[customer];
}

final class DebtCustomerCreated extends DebtsEvent {
  const DebtCustomerCreated({required this.name, this.phone = ''});

  final String name;
  final String phone;

  @override
  List<Object?> get props => <Object?>[name, phone];
}

final class DebtCustomerUpdated extends DebtsEvent {
  const DebtCustomerUpdated({
    required this.id,
    required this.name,
    this.phone = '',
  });

  final int id;
  final String name;
  final String phone;

  @override
  List<Object?> get props => <Object?>[id, name, phone];
}

final class DebtCustomerDeleted extends DebtsEvent {
  const DebtCustomerDeleted(this.id);

  final int id;

  @override
  List<Object?> get props => <Object?>[id];
}

final class DebtSinglePaymentSubmitted extends DebtsEvent {
  const DebtSinglePaymentSubmitted({
    required this.debt,
    required this.amount,
    this.note = '',
  });

  final Debt debt;
  final int amount;
  final String note;

  @override
  List<Object?> get props => <Object?>[debt, amount, note];
}

final class DebtBulkFifoPaymentSubmitted extends DebtsEvent {
  const DebtBulkFifoPaymentSubmitted({
    required this.amount,
    this.note = '',
  });

  final int amount;
  final String note;

  @override
  List<Object?> get props => <Object?>[amount, note];
}

final class _DebtsTablesChanged extends DebtsEvent {
  const _DebtsTablesChanged();
}

final class _CustomerDebtsUpdated extends DebtsEvent {
  const _CustomerDebtsUpdated(this.debts);

  final List<Debt> debts;

  @override
  List<Object?> get props => <Object?>[debts];
}
