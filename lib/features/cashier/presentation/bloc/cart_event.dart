part of 'cart_bloc.dart';

sealed class CartEvent extends Equatable {
  const CartEvent();

  @override
  List<Object?> get props => <Object?>[];
}

final class CartStarted extends CartEvent {
  const CartStarted();
}

final class CartWholesaleToggled extends CartEvent {
  const CartWholesaleToggled(this.isWholesale);

  final bool isWholesale;

  @override
  List<Object?> get props => <Object?>[isWholesale];
}

final class CartProductAdded extends CartEvent {
  const CartProductAdded(this.product);

  final Product product;

  @override
  List<Object?> get props => <Object?>[product];
}

final class CartProductDecremented extends CartEvent {
  const CartProductDecremented(this.product);

  final Product product;

  @override
  List<Object?> get props => <Object?>[product];
}

final class CartCustomItemAdded extends CartEvent {
  const CartCustomItemAdded({
    required this.name,
    required this.price,
    required this.qty,
  });

  final String name;
  final int price;
  final int qty;

  @override
  List<Object?> get props => <Object?>[name, price, qty];
}

final class CartItemQuantityUpdated extends CartEvent {
  const CartItemQuantityUpdated({
    required this.cartItemId,
    required this.qty,
  });

  final String cartItemId;
  final int qty;

  @override
  List<Object?> get props => <Object?>[cartItemId, qty];
}

final class CartItemRemoved extends CartEvent {
  const CartItemRemoved(this.cartItemId);

  final String cartItemId;

  @override
  List<Object?> get props => <Object?>[cartItemId];
}

final class CartItemRestored extends CartEvent {
  const CartItemRestored(this.item, {this.index});

  final CartItem item;
  final int? index;

  @override
  List<Object?> get props => <Object?>[item, index];
}

final class CartCleared extends CartEvent {
  const CartCleared();
}

final class CartHeld extends CartEvent {
  const CartHeld({this.note = ''});

  final String note;

  @override
  List<Object?> get props => <Object?>[note];
}

final class CartResumed extends CartEvent {
  const CartResumed(this.heldCartId);

  final String heldCartId;

  @override
  List<Object?> get props => <Object?>[heldCartId];
}

final class CartHeldDeleted extends CartEvent {
  const CartHeldDeleted(this.heldCartId);

  final String heldCartId;

  @override
  List<Object?> get props => <Object?>[heldCartId];
}

final class _HeldCartsUpdated extends CartEvent {
  const _HeldCartsUpdated(this.heldCarts);

  final List<HeldCart> heldCarts;

  @override
  List<Object?> get props => <Object?>[heldCarts];
}
