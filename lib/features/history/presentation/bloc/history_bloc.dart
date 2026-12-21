import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../../core/pagination/paginated_result.dart';
import '../../../cashier/domain/repositories/cashier_repository.dart';
import '../../../debts/domain/repositories/debt_repository.dart';
import '../../domain/entities/history_entry.dart';

export '../../domain/entities/history_entry.dart';

part 'history_event.dart';
part 'history_state.dart';

class HistoryBloc extends Bloc<HistoryEvent, HistoryState> {
  HistoryBloc({
    required this._cashierRepository,
    required this._debtRepository,
  }) : super(
          HistoryState(
            startDate: DateTime.now(),
            endDate: DateTime.now(),
          ),
        ) {
    on<HistoryLoaded>(_onLoaded);
    on<HistoryRefreshed>(_onRefreshed);
    on<_HistoryTablesChanged>(_onTablesChanged);
    on<HistoryDateRangeChanged>(_onDateRangeChanged);
    on<HistoryFilterChanged>(_onFilterChanged);
    on<HistoryLoadMoreRequested>(_onLoadMore);
    on<HistoryTransactionVoidRequested>(_onTransactionVoidRequested);
  }

  final CashierRepository _cashierRepository;
  final DebtRepository _debtRepository;
  StreamSubscription<void>? _changesSub;
  int _generation = 0;

  void _ensureWatchingChanges() {
    _changesSub ??= _cashierRepository.watchHistoryChanges().listen((_) {
      if (!isClosed) {
        add(const _HistoryTablesChanged());
      }
    });
  }

  Future<void> _reload(
    Emitter<HistoryState> emit, {
    required DateTime? startDate,
    required DateTime? endDate,
    required HistoryFeedFilter filter,
    bool showLoadingSpinner = true,
  }) async {
    final int gen = ++_generation;
    emit(
      state.copyWith(
        startDate: startDate,
        clearStartDate: startDate == null,
        endDate: endDate,
        clearEndDate: endDate == null,
        filter: filter,
        hasMore: showLoadingSpinner ? false : state.hasMore,
        isLoading: showLoadingSpinner,
        isLoadingMore: false,
      ),
    );

    try {
      final (
        HistoryPeriodSummary periodSummary,
        int debtPaymentsTotal,
        int remainingDebt,
        PaginatedResult<HistoryFeedEntry> firstPage,
      ) = await (
        _cashierRepository.getHistoryPeriodSummary(
          startDate: startDate,
          endDate: endDate,
        ),
        _debtRepository.getDebtPaymentsTotalInRange(
          startDate: startDate,
          endDate: endDate,
        ),
        _debtRepository.getRemainingDebtInRange(
          startDate: startDate,
          endDate: endDate,
        ),
        _cashierRepository.getHistoryFeedPage(
          startDate: startDate,
          endDate: endDate,
          filter: filter,
          limit: AppConstants.defaultPageSize,
          offset: 0,
        ),
      ).wait;

      if (gen != _generation) return;

      // Revenue = cash/qris totals + debt_payments in range (avoids double-counting DP).
      emit(
        state.copyWith(
          allEntries: firstPage.items,
          hasMore: firstPage.hasMore,
          totalRevenue: periodSummary.nonDebtRevenue + debtPaymentsTotal,
          cashRevenue: periodSummary.cashRevenue,
          cashCount: periodSummary.cashCount,
          qrisRevenue: periodSummary.qrisRevenue,
          qrisCount: periodSummary.qrisCount,
          debtPaymentsCollected: debtPaymentsTotal,
          debtSalesTotal: periodSummary.debtSalesTotal,
          debtCount: periodSummary.debtCount,
          remainingDebt: remainingDebt,
          transactionCount: periodSummary.transactionCount,
          bestSeller: periodSummary.bestSeller,
          bestSellerName: periodSummary.bestSellerName,
          bestSellerQty: periodSummary.bestSellerQty,
          clearBestSeller: periodSummary.bestSeller == null,
          largestTransaction: periodSummary.largestTransaction,
          isLoading: false,
          isLoadingMore: false,
        ),
      );
    } on Object {
      if (gen != _generation) return;
      emit(
        state.copyWith(
          isLoading: false,
          isLoadingMore: false,
        ),
      );
    }
  }

  Future<void> _onLoaded(
    HistoryLoaded event,
    Emitter<HistoryState> emit,
  ) {
    _ensureWatchingChanges();
    return _reload(
      emit,
      startDate: state.startDate,
      endDate: state.endDate,
      filter: state.filter,
    );
  }

  Future<void> _onRefreshed(
    HistoryRefreshed event,
    Emitter<HistoryState> emit,
  ) async {
    _ensureWatchingChanges();
    try {
      await _reload(
        emit,
        startDate: state.startDate,
        endDate: state.endDate,
        filter: state.filter,
        showLoadingSpinner: false,
      );
    } finally {
      if (event.completer != null && !event.completer!.isCompleted) {
        event.completer!.complete();
      }
    }
  }

  Future<void> _onTablesChanged(
    _HistoryTablesChanged event,
    Emitter<HistoryState> emit,
  ) {
    return _reload(
      emit,
      startDate: state.startDate,
      endDate: state.endDate,
      filter: state.filter,
      showLoadingSpinner: false,
    );
  }

  Future<void> _onDateRangeChanged(
    HistoryDateRangeChanged event,
    Emitter<HistoryState> emit,
  ) {
    _ensureWatchingChanges();
    return _reload(
      emit,
      startDate: event.startDate,
      endDate: event.endDate,
      filter: state.filter,
    );
  }

  Future<void> _onFilterChanged(
    HistoryFilterChanged event,
    Emitter<HistoryState> emit,
  ) async {
    _ensureWatchingChanges();
    final int gen = ++_generation;
    emit(
      state.copyWith(
        filter: event.filter,
        hasMore: false,
        isLoading: true,
        isLoadingMore: false,
      ),
    );

    try {
      final PaginatedResult<HistoryFeedEntry> firstPage =
          await _cashierRepository.getHistoryFeedPage(
        startDate: state.startDate,
        endDate: state.endDate,
        filter: event.filter,
        limit: AppConstants.defaultPageSize,
        offset: 0,
      );
      if (gen != _generation) return;

      emit(
        state.copyWith(
          allEntries: firstPage.items,
          hasMore: firstPage.hasMore,
          isLoading: false,
          isLoadingMore: false,
        ),
      );
    } on Object {
      if (gen != _generation) return;
      emit(
        state.copyWith(
          isLoading: false,
          isLoadingMore: false,
        ),
      );
    }
  }

  Future<void> _onLoadMore(
    HistoryLoadMoreRequested event,
    Emitter<HistoryState> emit,
  ) async {
    if (!state.canLoadMore) return;
    final int gen = _generation;
    emit(state.copyWith(isLoadingMore: true));

    try {
      final PaginatedResult<HistoryFeedEntry> nextPage =
          await _cashierRepository.getHistoryFeedPage(
        startDate: state.startDate,
        endDate: state.endDate,
        filter: state.filter,
        limit: AppConstants.defaultPageSize,
        offset: state.allEntries.length,
      );
      if (gen != _generation) return;

      emit(
        state.copyWith(
          allEntries: <HistoryFeedEntry>[
            ...state.allEntries,
            ...nextPage.items,
          ],
          hasMore: nextPage.hasMore,
          isLoadingMore: false,
        ),
      );
    } on Object {
      if (gen != _generation) return;
      emit(state.copyWith(isLoadingMore: false));
    }
  }

  Future<void> _onTransactionVoidRequested(
    HistoryTransactionVoidRequested event,
    Emitter<HistoryState> emit,
  ) async {
    if (state.isVoiding) {
      if (event.completer != null && !event.completer!.isCompleted) {
        event.completer!.complete(false);
      }
      return;
    }

    emit(state.copyWith(isVoiding: true));
    bool succeeded = false;
    try {
      final Result<void> result =
          await _cashierRepository.voidTransaction(event.transactionId);
      result.fold(
        onSuccess: (_) {
          succeeded = true;
          emit(
            state.copyWith(
              isVoiding: false,
              feedbackType: HistoryFeedbackType.voided,
              clearFailure: true,
              feedbackNonce: state.feedbackNonce + 1,
            ),
          );
        },
        onFailure: (Failure failure) {
          emit(
            state.copyWith(
              isVoiding: false,
              feedbackType: HistoryFeedbackType.error,
              failure: failure,
              feedbackNonce: state.feedbackNonce + 1,
            ),
          );
        },
      );
      if (succeeded) {
        await _reload(
          emit,
          startDate: state.startDate,
          endDate: state.endDate,
          filter: state.filter,
          showLoadingSpinner: false,
        );
      }
    } finally {
      if (event.completer != null && !event.completer!.isCompleted) {
        event.completer!.complete(succeeded);
      }
    }
  }

  @override
  Future<void> close() async {
    await _changesSub?.cancel();
    return super.close();
  }
}
