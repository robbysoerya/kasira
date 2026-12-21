part of 'checkout_bloc.dart';

sealed class CheckoutEvent extends Equatable {
  const CheckoutEvent();

  @override
  List<Object?> get props => <Object?>[];
}

final class CheckoutNumpadKeyPressed extends CheckoutEvent {
  const CheckoutNumpadKeyPressed(this.key);

  final String key;

  @override
  List<Object?> get props => <Object?>[key];
}

final class CheckoutExactCashApplied extends CheckoutEvent {
  const CheckoutExactCashApplied(this.total);

  final int total;

  @override
  List<Object?> get props => <Object?>[total];
}

final class CheckoutPaymentReset extends CheckoutEvent {
  const CheckoutPaymentReset();
}

final class CheckoutCashSubmitted extends CheckoutEvent {
  const CheckoutCashSubmitted({
    required this.total,
    required this.items,
  });

  final int total;
  final List<CartItem> items;

  @override
  List<Object?> get props => <Object?>[total, items];
}

final class CheckoutQrisSubmitted extends CheckoutEvent {
  const CheckoutQrisSubmitted({
    required this.total,
    required this.items,
  });

  final int total;
  final List<CartItem> items;

  @override
  List<Object?> get props => <Object?>[total, items];
}

final class CheckoutDebtSubmitted extends CheckoutEvent {
  const CheckoutDebtSubmitted({
    required this.total,
    required this.customer,
    required this.items,
  });

  final int total;
  final Customer customer;
  final List<CartItem> items;

  @override
  List<Object?> get props => <Object?>[total, customer, items];
}
