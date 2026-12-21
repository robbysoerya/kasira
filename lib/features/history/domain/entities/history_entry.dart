import 'package:equatable/equatable.dart';

import '../../../cashier/domain/entities/cart_item.dart';
import '../../../debts/domain/entities/customer.dart';

enum HistoryFeedFilter { all, transaction, debtPayment }

sealed class HistoryFeedEntry extends Equatable {
  const HistoryFeedEntry();

  DateTime get createdAt;
}

final class HistoryTransactionEntry extends HistoryFeedEntry {
  const HistoryTransactionEntry(this.transaction);

  final TransactionRecord transaction;

  @override
  DateTime get createdAt => transaction.createdAt;

  @override
  List<Object?> get props => <Object?>[transaction];
}

final class HistoryDebtPaymentEntry extends HistoryFeedEntry {
  const HistoryDebtPaymentEntry(this.payment);

  final DebtPaymentRecord payment;

  @override
  DateTime get createdAt => payment.createdAt;

  @override
  List<Object?> get props => <Object?>[payment];
}

/// Aggregated SQLite KPI metrics for the selected history date range.
class HistoryPeriodSummary extends Equatable {
  const HistoryPeriodSummary({
    required this.nonDebtRevenue,
    required this.largestTransaction,
    this.transactionCount = 0,
    this.cashRevenue = 0,
    this.cashCount = 0,
    this.qrisRevenue = 0,
    this.qrisCount = 0,
    this.debtSalesTotal = 0,
    this.debtCount = 0,
    this.bestSeller,
    this.bestSellerName,
    this.bestSellerQty = 0,
  });

  final int nonDebtRevenue;
  final int largestTransaction;
  final int transactionCount;
  final int cashRevenue;
  final int cashCount;
  final int qrisRevenue;
  final int qrisCount;
  final int debtSalesTotal;
  final int debtCount;
  final String? bestSeller;
  final String? bestSellerName;
  final int bestSellerQty;

  @override
  List<Object?> get props => <Object?>[
        nonDebtRevenue,
        largestTransaction,
        transactionCount,
        cashRevenue,
        cashCount,
        qrisRevenue,
        qrisCount,
        debtSalesTotal,
        debtCount,
        bestSeller,
        bestSellerName,
        bestSellerQty,
      ];
}
