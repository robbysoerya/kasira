import 'package:equatable/equatable.dart';

enum PrinterPaperWidth {
  mm58,
  mm80;

  static PrinterPaperWidth fromString(String? raw) {
    return raw == 'mm80' ? PrinterPaperWidth.mm80 : PrinterPaperWidth.mm58;
  }
}

class PrinterDevice extends Equatable {
  const PrinterDevice({
    required this.id,
    required this.name,
  });

  final String id;
  final String name;

  String get displayName => name.isEmpty ? id : name;

  @override
  List<Object?> get props => <Object?>[id, name];
}

class StoreProfile extends Equatable {
  const StoreProfile({
    required this.name,
    required this.address,
    required this.phone,
    required this.receiptFooter,
  });

  final String name;
  final String address;
  final String phone;
  final String receiptFooter;

  @override
  List<Object?> get props => <Object?>[name, address, phone, receiptFooter];
}

enum PaymentMethodType {
  cash,
  qris,
  debt;

  static PaymentMethodType fromString(String raw) {
    return switch (raw) {
      'qris' => PaymentMethodType.qris,
      'debt' => PaymentMethodType.debt,
      _ => PaymentMethodType.cash,
    };
  }
}

class ReceiptLineItem extends Equatable {
  const ReceiptLineItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.qty,
  });

  final String productId;
  final String name;
  final int price;
  final int qty;

  int get subtotal => price * qty;

  @override
  List<Object?> get props => <Object?>[productId, name, price, qty];
}

class ReceiptData extends Equatable {
  const ReceiptData({
    required this.transactionId,
    required this.createdAt,
    required this.total,
    required this.payment,
    required this.change,
    required this.paymentType,
    required this.items,
    this.customerName,
  });

  final int transactionId;
  final DateTime createdAt;
  final int total;
  final int payment;
  final int change;
  final PaymentMethodType paymentType;
  final List<ReceiptLineItem> items;
  final String? customerName;

  int get remainingDebt => total - payment;

  @override
  List<Object?> get props => <Object?>[
        transactionId,
        createdAt,
        total,
        payment,
        change,
        paymentType,
        items,
        customerName,
      ];
}

/// Shift / period cashier closing summary (Z-report) payload for printing & sharing.
class ClosingReportData extends Equatable {
  const ClosingReportData({
    required this.periodLabel,
    required this.generatedAt,
    required this.totalRevenue,
    required this.cashRevenue,
    required this.cashCount,
    required this.qrisRevenue,
    required this.qrisCount,
    required this.debtPaymentsCollected,
    required this.debtSalesTotal,
    required this.debtCount,
    required this.remainingDebt,
    required this.transactionCount,
    this.bestSeller,
    this.actualCashCounted,
  });

  final String periodLabel;
  final DateTime generatedAt;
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
  final int? actualCashCounted;

  int get expectedCashInDrawer => cashRevenue + debtPaymentsCollected;

  int? get cashVariance => actualCashCounted == null
      ? null
      : actualCashCounted! - expectedCashInDrawer;

  @override
  List<Object?> get props => <Object?>[
        periodLabel,
        generatedAt,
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
        actualCashCounted,
      ];
}

/// Proof-of-payment payload for printing & sharing a debt repayment receipt.
class DebtPaymentReceiptData extends Equatable {
  const DebtPaymentReceiptData({
    required this.paymentId,
    required this.customerName,
    required this.amount,
    required this.createdAt,
    this.note = '',
    this.remainingDebt,
    this.transactionId,
  });

  final int paymentId;
  final String customerName;
  final int amount;
  final DateTime createdAt;
  final String note;
  final int? remainingDebt;
  final int? transactionId;

  bool get isPaidOff => remainingDebt != null && remainingDebt! <= 0;

  @override
  List<Object?> get props => <Object?>[
        paymentId,
        customerName,
        amount,
        createdAt,
        note,
        remainingDebt,
        transactionId,
      ];
}
