import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../debts/domain/entities/customer.dart';
import '../../../printer/domain/entities/printer_device.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/repositories/cashier_repository.dart';

part 'checkout_event.dart';
part 'checkout_state.dart';

class CheckoutBloc extends Bloc<CheckoutEvent, CheckoutState> {
  CheckoutBloc({required this._repository})
      : super(const CheckoutState()) {
    on<CheckoutNumpadKeyPressed>(_onNumpadPressed);
    on<CheckoutExactCashApplied>(_onExactCash);
    on<CheckoutPaymentReset>(_onReset);
    on<CheckoutCashSubmitted>(_onCashSubmitted);
    on<CheckoutQrisSubmitted>(_onQrisSubmitted);
    on<CheckoutDebtSubmitted>(_onDebtSubmitted);
  }

  final CashierRepository _repository;

  void _onNumpadPressed(
    CheckoutNumpadKeyPressed event,
    Emitter<CheckoutState> emit,
  ) {
    final String current = state.paymentInput;
    if (event.key == 'BACK') {
      final String next =
          current.length <= 1 ? '0' : current.substring(0, current.length - 1);
      emit(state.copyWith(paymentInput: next));
      return;
    }

    if (current == '0' && (event.key == '0' || event.key == '000')) {
      return;
    }

    final String next = current == '0' ? event.key : '$current${event.key}';
    if (next.length > AppConstants.maxPaymentInputDigits) return;
    emit(state.copyWith(paymentInput: next));
  }

  void _onExactCash(
    CheckoutExactCashApplied event,
    Emitter<CheckoutState> emit,
  ) {
    emit(state.copyWith(paymentInput: event.total.toString()));
  }

  void _onReset(CheckoutPaymentReset event, Emitter<CheckoutState> emit) {
    emit(state.copyWith(paymentInput: '0'));
  }

  Future<void> _onCashSubmitted(
    CheckoutCashSubmitted event,
    Emitter<CheckoutState> emit,
  ) async {
    if (state.isSubmitting) return;
    final int payment = state.paymentAmount;
    final int change = payment - event.total;
    if (event.items.isEmpty || change < 0) return;

    emit(state.copyWith(isSubmitting: true, clearFailure: true));
    final Result<ReceiptData> result = await _repository.createCashCheckout(
      total: event.total,
      payment: payment,
      change: change,
      items: event.items,
    );

    result.fold(
      onSuccess: (ReceiptData receipt) => emit(
        state.copyWith(
          isSubmitting: false,
          paymentInput: '0',
          lastReceipt: receipt,
          receiptNonce: state.receiptNonce + 1,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          isSubmitting: false,
          failure: failure,
          errorNonce: state.errorNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onQrisSubmitted(
    CheckoutQrisSubmitted event,
    Emitter<CheckoutState> emit,
  ) async {
    if (state.isSubmitting || event.items.isEmpty) return;

    emit(state.copyWith(isSubmitting: true, clearFailure: true));
    final Result<ReceiptData> result = await _repository.createQrisCheckout(
      total: event.total,
      items: event.items,
    );

    result.fold(
      onSuccess: (ReceiptData receipt) => emit(
        state.copyWith(
          isSubmitting: false,
          paymentInput: '0',
          lastReceipt: receipt,
          receiptNonce: state.receiptNonce + 1,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          isSubmitting: false,
          failure: failure,
          errorNonce: state.errorNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onDebtSubmitted(
    CheckoutDebtSubmitted event,
    Emitter<CheckoutState> emit,
  ) async {
    if (state.isSubmitting || event.items.isEmpty) return;

    emit(state.copyWith(isSubmitting: true, clearFailure: true));
    final Result<ReceiptData> result = await _repository.createDebtCheckout(
      total: event.total,
      downPayment: state.paymentAmount,
      customer: event.customer,
      items: event.items,
    );

    result.fold(
      onSuccess: (ReceiptData receipt) => emit(
        state.copyWith(
          isSubmitting: false,
          paymentInput: '0',
          lastReceipt: receipt,
          receiptNonce: state.receiptNonce + 1,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          isSubmitting: false,
          failure: failure,
          errorNonce: state.errorNonce + 1,
        ),
      ),
    );
  }
}
