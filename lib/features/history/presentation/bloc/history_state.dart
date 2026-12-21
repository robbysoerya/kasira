part of 'history_bloc.dart';

enum HistoryFeedbackType { none, voided, error }

class HistoryState extends Equatable {
  const HistoryState({
    this.startDate,
    this.endDate,
    this.filter = HistoryFeedFilter.all,
    this.allEntries = const <HistoryFeedEntry>[],
    this.totalRevenue = 0,
    this.cashRevenue = 0,
    this.cashCount = 0,
    this.qrisRevenue = 0,
    this.qrisCount = 0,
    this.debtPaymentsCollected = 0,
    this.debtSalesTotal = 0,
    this.debtCount = 0,
    this.remainingDebt = 0,
    this.transactionCount = 0,
    this.bestSeller,
    this.bestSellerName,
    this.bestSellerQty = 0,
    this.largestTransaction = 0,
    this.hasMore = false,
    this.isLoading = true,
    this.isLoadingMore = false,
    this.isVoiding = false,
    this.feedbackType = HistoryFeedbackType.none,
    this.failure,
    this.feedbackNonce = 0,
  });

  final DateTime? startDate;
  final DateTime? endDate;
  final HistoryFeedFilter filter;
  final List<HistoryFeedEntry> allEntries;
  final int totalRevenue;
  final int cashRevenue;
  final int cashCount;
  final int qrisRevenue;
  final int qrisCount;
  final int debtPaymentsCollected;
  final int debtSalesTotal;
  final int debtCount;
  final int remainingDebt;
  final int transactionCount;
  final String? bestSeller;
  final String? bestSellerName;
  final int bestSellerQty;
  final int largestTransaction;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final bool isVoiding;
  final HistoryFeedbackType feedbackType;
  final Failure? failure;
  final int feedbackNonce;

  bool get canLoadMore => hasMore && !isLoading && !isLoadingMore;

  /// Physical cash expected in the register drawer (Cash sales + DP/debt settlements).
  int get expectedCashInDrawer => cashRevenue + debtPaymentsCollected;

  List<HistoryFeedEntry> get visibleEntries => allEntries;

  HistoryState copyWith({
    DateTime? startDate,
    bool clearStartDate = false,
    DateTime? endDate,
    bool clearEndDate = false,
    HistoryFeedFilter? filter,
    List<HistoryFeedEntry>? allEntries,
    int? totalRevenue,
    int? cashRevenue,
    int? cashCount,
    int? qrisRevenue,
    int? qrisCount,
    int? debtPaymentsCollected,
    int? debtSalesTotal,
    int? debtCount,
    int? remainingDebt,
    int? transactionCount,
    String? bestSeller,
    bool clearBestSeller = false,
    String? bestSellerName,
    int? bestSellerQty,
    int? largestTransaction,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    bool? isVoiding,
    HistoryFeedbackType? feedbackType,
    Failure? failure,
    bool clearFailure = false,
    int? feedbackNonce,
  }) {
    return HistoryState(
      startDate: clearStartDate ? null : (startDate ?? this.startDate),
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      filter: filter ?? this.filter,
      allEntries: allEntries ?? this.allEntries,
      totalRevenue: totalRevenue ?? this.totalRevenue,
      cashRevenue: cashRevenue ?? this.cashRevenue,
      cashCount: cashCount ?? this.cashCount,
      qrisRevenue: qrisRevenue ?? this.qrisRevenue,
      qrisCount: qrisCount ?? this.qrisCount,
      debtPaymentsCollected:
          debtPaymentsCollected ?? this.debtPaymentsCollected,
      debtSalesTotal: debtSalesTotal ?? this.debtSalesTotal,
      debtCount: debtCount ?? this.debtCount,
      remainingDebt: remainingDebt ?? this.remainingDebt,
      transactionCount: transactionCount ?? this.transactionCount,
      bestSeller: clearBestSeller ? null : (bestSeller ?? this.bestSeller),
      bestSellerName:
          clearBestSeller ? null : (bestSellerName ?? this.bestSellerName),
      bestSellerQty: clearBestSeller ? 0 : (bestSellerQty ?? this.bestSellerQty),
      largestTransaction: largestTransaction ?? this.largestTransaction,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isVoiding: isVoiding ?? this.isVoiding,
      feedbackType: feedbackType ?? this.feedbackType,
      failure: clearFailure ? null : (failure ?? this.failure),
      feedbackNonce: feedbackNonce ?? this.feedbackNonce,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        startDate,
        endDate,
        filter,
        allEntries,
        totalRevenue,
        cashRevenue,
        cashCount,
        qrisRevenue,
        qrisCount,
        debtPaymentsCollected,
        debtSalesTotal,
        debtCount,
        remainingDebt,
        transactionCount,
        bestSeller,
        bestSellerName,
        bestSellerQty,
        largestTransaction,
        hasMore,
        isLoading,
        isLoadingMore,
        isVoiding,
        feedbackType,
        failure,
        feedbackNonce,
      ];
}
