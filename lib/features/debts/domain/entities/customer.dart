import 'package:equatable/equatable.dart';

class Customer extends Equatable {
  const Customer({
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

enum DebtStatus {
  pending,
  partial,
  paid;

  static DebtStatus fromDbString(String raw) {
    return switch (raw) {
      'paid' || 'lunas' => DebtStatus.paid,
      'partial' => DebtStatus.partial,
      _ => DebtStatus.pending,
    };
  }

  /// Interoperable status value used in Web POS `.json.gz` v1 backups.
  String toWebBackupString() {
    return switch (this) {
      DebtStatus.paid => 'lunas',
      DebtStatus.partial => 'partial',
      DebtStatus.pending => 'pending',
    };
  }
}

enum DebtAgeSeverity { safe, warning, danger }

enum CustomerDebtFilter { all, active, paid }

class DebtPaymentRecord extends Equatable {
  const DebtPaymentRecord({
    required this.id,
    required this.debtId,
    required this.amount,
    required this.note,
    required this.createdAt,
    this.customerName,
  });

  final int id;
  final int debtId;
  final int amount;
  final String note;
  final DateTime createdAt;
  final String? customerName;

  @override
  List<Object?> get props => <Object?>[
        id,
        debtId,
        amount,
        note,
        createdAt,
        customerName,
      ];
}

class Debt extends Equatable {
  const Debt({
    required this.id,
    required this.customerId,
    required this.transactionId,
    required this.amount,
    required this.paidAmount,
    required this.status,
    required this.createdAt,
    this.payments = const <DebtPaymentRecord>[],
  });

  final int id;
  final int customerId;
  final int transactionId;
  final int amount;
  final int paidAmount;
  final DebtStatus status;
  final DateTime createdAt;
  final List<DebtPaymentRecord> payments;

  int get remainingAmount => amount - paidAmount;

  int ageInDays([DateTime? now]) {
    final DateTime reference = now ?? DateTime.now();
    return reference.difference(createdAt).inDays.clamp(0, 10000);
  }

  DebtAgeSeverity ageSeverity([DateTime? now]) {
    final int days = ageInDays(now);
    if (days > 30) return DebtAgeSeverity.danger;
    if (days > 7) return DebtAgeSeverity.warning;
    return DebtAgeSeverity.safe;
  }

  double ageProgress([DateTime? now]) {
    return (ageInDays(now) / 60.0).clamp(0.0, 1.0);
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        customerId,
        transactionId,
        amount,
        paidAmount,
        status,
        createdAt,
        payments,
      ];
}

class CustomerWithDebtSummary extends Equatable {
  const CustomerWithDebtSummary({
    required this.customer,
    required this.outstandingAmount,
    required this.severity,
    this.unpaidDebtCount = 0,
    this.oldestUnpaidDays = 0,
  });

  final Customer customer;
  final int outstandingAmount;
  final DebtAgeSeverity severity;
  final int unpaidDebtCount;
  final int oldestUnpaidDays;

  @override
  List<Object?> get props => <Object?>[
        customer,
        outstandingAmount,
        severity,
        unpaidDebtCount,
        oldestUnpaidDays,
      ];
}

class ReceivablesOverview extends Equatable {
  const ReceivablesOverview({
    required this.totalReceivables,
    required this.activeCustomerCount,
  });

  final int totalReceivables;
  final int activeCustomerCount;

  @override
  List<Object?> get props => <Object?>[totalReceivables, activeCustomerCount];
}
