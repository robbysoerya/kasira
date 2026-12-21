part of 'history_bloc.dart';

sealed class HistoryEvent extends Equatable {
  const HistoryEvent();

  @override
  List<Object?> get props => <Object?>[];
}

final class HistoryLoaded extends HistoryEvent {
  const HistoryLoaded();
}

final class HistoryRefreshed extends HistoryEvent {
  const HistoryRefreshed({this.completer});

  final Completer<void>? completer;

  @override
  List<Object?> get props => <Object?>[];
}

final class _HistoryTablesChanged extends HistoryEvent {
  const _HistoryTablesChanged();
}

final class HistoryDateRangeChanged extends HistoryEvent {
  const HistoryDateRangeChanged({
    this.startDate,
    this.endDate,
  });

  final DateTime? startDate;
  final DateTime? endDate;

  @override
  List<Object?> get props => <Object?>[startDate, endDate];
}

final class HistoryFilterChanged extends HistoryEvent {
  const HistoryFilterChanged(this.filter);

  final HistoryFeedFilter filter;

  @override
  List<Object?> get props => <Object?>[filter];
}

final class HistoryLoadMoreRequested extends HistoryEvent {
  const HistoryLoadMoreRequested();
}

final class HistoryTransactionVoidRequested extends HistoryEvent {
  const HistoryTransactionVoidRequested(
    this.transactionId, {
    this.completer,
  });

  final int transactionId;
  final Completer<bool>? completer;

  @override
  List<Object?> get props => <Object?>[transactionId];
}
