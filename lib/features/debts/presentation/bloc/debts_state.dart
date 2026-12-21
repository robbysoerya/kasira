part of 'debts_bloc.dart';

enum DebtsFeedbackType {
  none,
  customerAdded,
  customerUpdated,
  customerDeleted,
  paymentRecorded,
  paidOff,
  error,
}

class DebtsState extends Equatable {
  const DebtsState({
    this.customers = const <CustomerWithDebtSummary>[],
    this.searchQuery = '',
    this.filter = CustomerDebtFilter.all,
    this.totalReceivables,
    this.activeDebtCustomerCount,
    this.hasMore = false,
    this.selectedCustomer,
    this.selectedCustomerDebts = const <Debt>[],
    this.isLoading = true,
    this.isLoadingDetail = false,
    this.isLoadingMore = false,
    this.isSubmitting = false,
    this.feedbackType = DebtsFeedbackType.none,
    this.failure,
    this.feedbackNonce = 0,
  });

  final List<CustomerWithDebtSummary> customers;
  final String searchQuery;
  final CustomerDebtFilter filter;
  final int? totalReceivables;
  final int? activeDebtCustomerCount;
  final bool hasMore;
  final Customer? selectedCustomer;
  final List<Debt> selectedCustomerDebts;
  final bool isLoading;
  final bool isLoadingDetail;
  final bool isLoadingMore;
  final bool isSubmitting;
  final DebtsFeedbackType feedbackType;
  final Failure? failure;
  final int feedbackNonce;

  bool get canLoadMore => hasMore && !isLoading && !isLoadingMore;

  List<CustomerWithDebtSummary> get filteredCustomers => customers;

  int get resolvedTotalReceivables =>
      totalReceivables ??
      customers.fold<int>(
        0,
        (int sum, CustomerWithDebtSummary c) => sum + c.outstandingAmount,
      );

  int get resolvedActiveDebtCustomers =>
      activeDebtCustomerCount ??
      customers
          .where((CustomerWithDebtSummary c) => c.outstandingAmount > 0)
          .length;

  List<Debt> get unpaidDebts => selectedCustomerDebts
      .where((Debt d) => d.status != DebtStatus.paid)
      .toList(growable: false);

  int get selectedOutstanding => unpaidDebts.fold<int>(
        0,
        (int sum, Debt d) => sum + d.remainingAmount,
      );

  DebtsState copyWith({
    List<CustomerWithDebtSummary>? customers,
    String? searchQuery,
    CustomerDebtFilter? filter,
    int? totalReceivables,
    int? activeDebtCustomerCount,
    bool? hasMore,
    Customer? selectedCustomer,
    bool clearSelectedCustomer = false,
    List<Debt>? selectedCustomerDebts,
    bool? isLoading,
    bool? isLoadingDetail,
    bool? isLoadingMore,
    bool? isSubmitting,
    DebtsFeedbackType? feedbackType,
    Failure? failure,
    bool clearFailure = false,
    int? feedbackNonce,
  }) {
    return DebtsState(
      customers: customers ?? this.customers,
      searchQuery: searchQuery ?? this.searchQuery,
      filter: filter ?? this.filter,
      totalReceivables: totalReceivables ?? this.totalReceivables,
      activeDebtCustomerCount:
          activeDebtCustomerCount ?? this.activeDebtCustomerCount,
      hasMore: hasMore ?? this.hasMore,
      selectedCustomer: clearSelectedCustomer
          ? null
          : (selectedCustomer ?? this.selectedCustomer),
      selectedCustomerDebts:
          selectedCustomerDebts ?? this.selectedCustomerDebts,
      isLoading: isLoading ?? this.isLoading,
      isLoadingDetail: isLoadingDetail ?? this.isLoadingDetail,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      feedbackType: feedbackType ?? this.feedbackType,
      failure: clearFailure ? null : (failure ?? this.failure),
      feedbackNonce: feedbackNonce ?? this.feedbackNonce,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        customers,
        searchQuery,
        filter,
        totalReceivables,
        activeDebtCustomerCount,
        hasMore,
        selectedCustomer,
        selectedCustomerDebts,
        isLoading,
        isLoadingDetail,
        isLoadingMore,
        isSubmitting,
        feedbackType,
        failure,
        feedbackNonce,
      ];
}
