import 'dart:async';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../../core/pagination/paginated_result.dart';
import '../../domain/entities/customer.dart';
import '../../domain/repositories/debt_repository.dart';

part 'debts_event.dart';
part 'debts_state.dart';

class DebtsBloc extends Bloc<DebtsEvent, DebtsState> {
  DebtsBloc({required this._repository}) : super(const DebtsState()) {
    on<DebtsStarted>(_onStarted);
    on<DebtsSearchChanged>(_onSearchChanged);
    on<DebtsFilterChanged>(_onFilterChanged);
    on<DebtsRefreshed>(_onRefreshed);
    on<DebtsLoadMoreRequested>(_onLoadMore);
    on<DebtCustomerSelected>(_onCustomerSelected);
    on<DebtCustomerCreated>(_onCustomerCreated);
    on<DebtCustomerUpdated>(_onCustomerUpdated);
    on<DebtCustomerDeleted>(_onCustomerDeleted);
    on<DebtSinglePaymentSubmitted>(_onSinglePayment);
    on<DebtBulkFifoPaymentSubmitted>(_onBulkFifoPayment);
    on<_DebtsTablesChanged>(_onTablesChanged);
    on<_CustomerDebtsUpdated>(_onDebtsUpdated);
  }

  final DebtRepository _repository;
  StreamSubscription<void>? _changesSub;
  StreamSubscription<List<Debt>>? _debtsSub;
  int _generation = 0;

  void _ensureWatchingChanges() {
    if (_changesSub != null) return;
    _changesSub = _repository.watchDebtChanges().listen((_) {
      if (!isClosed) {
        add(const _DebtsTablesChanged());
      }
    });
  }

  Future<void> _loadPageAndOverview(
    Emitter<DebtsState> emit, {
    required String query,
    required CustomerDebtFilter filter,
    required int limit,
    required bool showLoading,
  }) async {
    final int gen = ++_generation;
    emit(
      state.copyWith(
        searchQuery: query,
        filter: filter,
        hasMore: false,
        isLoading: showLoading,
        isLoadingMore: false,
      ),
    );

    try {
      final (
        PaginatedResult<CustomerWithDebtSummary> page,
        ReceivablesOverview overview,
      ) = await (
        _repository.getCustomersWithDebtSummaryPage(
          searchQuery: query,
          filter: filter,
          limit: limit,
          offset: 0,
        ),
        _repository.getReceivablesOverview(),
      ).wait;

      if (gen != _generation) return;

      emit(
        state.copyWith(
          customers: page.items,
          hasMore: page.hasMore,
          totalReceivables: overview.totalReceivables,
          activeDebtCustomerCount: overview.activeCustomerCount,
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

  Future<void> _onStarted(
    DebtsStarted event,
    Emitter<DebtsState> emit,
  ) async {
    _ensureWatchingChanges();
    await _loadPageAndOverview(
      emit,
      query: state.searchQuery,
      filter: state.filter,
      limit: AppConstants.defaultPageSize,
      showLoading: true,
    );
  }

  Future<void> _onSearchChanged(
    DebtsSearchChanged event,
    Emitter<DebtsState> emit,
  ) async {
    await _loadPageAndOverview(
      emit,
      query: event.query,
      filter: state.filter,
      limit: AppConstants.defaultPageSize,
      showLoading: false,
    );
  }

  Future<void> _onFilterChanged(
    DebtsFilterChanged event,
    Emitter<DebtsState> emit,
  ) async {
    await _loadPageAndOverview(
      emit,
      query: state.searchQuery,
      filter: event.filter,
      limit: AppConstants.defaultPageSize,
      showLoading: true,
    );
  }

  Future<void> _onRefreshed(
    DebtsRefreshed event,
    Emitter<DebtsState> emit,
  ) async {
    _ensureWatchingChanges();
    try {
      final int loadedCount =
          math.max(AppConstants.defaultPageSize, state.customers.length);
      await _loadPageAndOverview(
        emit,
        query: state.searchQuery,
        filter: state.filter,
        limit: loadedCount,
        showLoading: false,
      );
    } finally {
      if (event.completer != null && !event.completer!.isCompleted) {
        event.completer!.complete();
      }
    }
  }

  Future<void> _onLoadMore(
    DebtsLoadMoreRequested event,
    Emitter<DebtsState> emit,
  ) async {
    if (!state.canLoadMore) return;
    final int gen = _generation;
    emit(state.copyWith(isLoadingMore: true));

    try {
      final PaginatedResult<CustomerWithDebtSummary> nextPage =
          await _repository.getCustomersWithDebtSummaryPage(
        searchQuery: state.searchQuery,
        filter: state.filter,
        limit: AppConstants.defaultPageSize,
        offset: state.customers.length,
      );
      if (gen != _generation) return;

      emit(
        state.copyWith(
          customers: <CustomerWithDebtSummary>[
            ...state.customers,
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

  Future<void> _onTablesChanged(
    _DebtsTablesChanged event,
    Emitter<DebtsState> emit,
  ) async {
    if (state.isLoading) return;
    final int loadedCount =
        math.max(AppConstants.defaultPageSize, state.customers.length);
    await _loadPageAndOverview(
      emit,
      query: state.searchQuery,
      filter: state.filter,
      limit: loadedCount,
      showLoading: false,
    );
  }

  void _onCustomerSelected(
    DebtCustomerSelected event,
    Emitter<DebtsState> emit,
  ) {
    unawaited(_debtsSub?.cancel());
    if (event.customer == null) {
      emit(
        state.copyWith(
          clearSelectedCustomer: true,
          selectedCustomerDebts: const <Debt>[],
          isLoadingDetail: false,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        selectedCustomer: event.customer,
        selectedCustomerDebts: const <Debt>[],
        isLoadingDetail: true,
      ),
    );
    _debtsSub = _repository
        .watchCustomerDebtsWithPayments(event.customer!.id)
        .listen((List<Debt> debts) {
      if (!isClosed) {
        add(_CustomerDebtsUpdated(debts));
      }
    });
  }

  void _onDebtsUpdated(_CustomerDebtsUpdated event, Emitter<DebtsState> emit) {
    emit(
      state.copyWith(
        selectedCustomerDebts: event.debts,
        isLoadingDetail: false,
      ),
    );
  }

  Future<void> _onCustomerCreated(
    DebtCustomerCreated event,
    Emitter<DebtsState> emit,
  ) async {
    final Result<Customer> result = await _repository.addCustomer(
      name: event.name,
      phone: event.phone,
    );
    result.fold(
      onSuccess: (Customer created) {
        emit(
          state.copyWith(
            feedbackType: DebtsFeedbackType.customerAdded,
            clearFailure: true,
            feedbackNonce: state.feedbackNonce + 1,
          ),
        );
        add(DebtCustomerSelected(created));
      },
      onFailure: (Failure failure) => emit(
        state.copyWith(
          feedbackType: DebtsFeedbackType.error,
          failure: failure,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onCustomerUpdated(
    DebtCustomerUpdated event,
    Emitter<DebtsState> emit,
  ) async {
    final Result<Customer> result = await _repository.updateCustomer(
      id: event.id,
      name: event.name,
      phone: event.phone,
    );
    result.fold(
      onSuccess: (Customer updated) {
        final bool isSelected = state.selectedCustomer?.id == updated.id;
        emit(
          state.copyWith(
            selectedCustomer: isSelected ? updated : state.selectedCustomer,
            feedbackType: DebtsFeedbackType.customerUpdated,
            clearFailure: true,
            feedbackNonce: state.feedbackNonce + 1,
          ),
        );
      },
      onFailure: (Failure failure) => emit(
        state.copyWith(
          feedbackType: DebtsFeedbackType.error,
          failure: failure,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onCustomerDeleted(
    DebtCustomerDeleted event,
    Emitter<DebtsState> emit,
  ) async {
    final Result<void> result = await _repository.deleteCustomer(event.id);
    result.fold(
      onSuccess: (_) {
        final bool wasSelected = state.selectedCustomer?.id == event.id;
        if (wasSelected) {
          unawaited(_debtsSub?.cancel());
        }
        emit(
          state.copyWith(
            clearSelectedCustomer: wasSelected,
            selectedCustomerDebts: wasSelected
                ? const <Debt>[]
                : state.selectedCustomerDebts,
            feedbackType: DebtsFeedbackType.customerDeleted,
            clearFailure: true,
            feedbackNonce: state.feedbackNonce + 1,
          ),
        );
      },
      onFailure: (Failure failure) => emit(
        state.copyWith(
          feedbackType: DebtsFeedbackType.error,
          failure: failure,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onSinglePayment(
    DebtSinglePaymentSubmitted event,
    Emitter<DebtsState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true, clearFailure: true));
    final bool paysOff = event.amount >= event.debt.remainingAmount;
    final Result<void> result = await _repository.recordSinglePayment(
      debt: event.debt,
      amount: event.amount,
      note: event.note,
    );
    result.fold(
      onSuccess: (_) => emit(
        state.copyWith(
          isSubmitting: false,
          feedbackType: paysOff
              ? DebtsFeedbackType.paidOff
              : DebtsFeedbackType.paymentRecorded,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          isSubmitting: false,
          feedbackType: DebtsFeedbackType.error,
          failure: failure,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onBulkFifoPayment(
    DebtBulkFifoPaymentSubmitted event,
    Emitter<DebtsState> emit,
  ) async {
    final List<Debt> unpaid = state.unpaidDebts;
    if (unpaid.isEmpty) return;

    emit(state.copyWith(isSubmitting: true, clearFailure: true));
    final bool paysOffAll = event.amount >= state.selectedOutstanding;
    final Result<void> result = await _repository.recordBulkFifoPayment(
      unpaidDebts: unpaid,
      amount: event.amount,
      note: event.note,
    );
    result.fold(
      onSuccess: (_) => emit(
        state.copyWith(
          isSubmitting: false,
          feedbackType: paysOffAll
              ? DebtsFeedbackType.paidOff
              : DebtsFeedbackType.paymentRecorded,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          isSubmitting: false,
          feedbackType: DebtsFeedbackType.error,
          failure: failure,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _changesSub?.cancel();
    await _debtsSub?.cancel();
    return super.close();
  }
}
