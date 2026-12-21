part of 'checkout_bloc.dart';

class CheckoutState extends Equatable {
  const CheckoutState({
    this.paymentInput = '0',
    this.isSubmitting = false,
    this.lastReceipt,
    this.failure,
    this.receiptNonce = 0,
    this.errorNonce = 0,
  });

  final String paymentInput;
  final bool isSubmitting;
  final ReceiptData? lastReceipt;
  final Failure? failure;
  final int receiptNonce;
  final int errorNonce;

  int get paymentAmount => int.tryParse(paymentInput) ?? 0;

  CheckoutState copyWith({
    String? paymentInput,
    bool? isSubmitting,
    ReceiptData? lastReceipt,
    Failure? failure,
    bool clearFailure = false,
    int? receiptNonce,
    int? errorNonce,
  }) {
    return CheckoutState(
      paymentInput: paymentInput ?? this.paymentInput,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      lastReceipt: lastReceipt ?? this.lastReceipt,
      failure: clearFailure ? null : (failure ?? this.failure),
      receiptNonce: receiptNonce ?? this.receiptNonce,
      errorNonce: errorNonce ?? this.errorNonce,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        paymentInput,
        isSubmitting,
        lastReceipt,
        failure,
        receiptNonce,
        errorNonce,
      ];
}
