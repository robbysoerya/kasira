part of 'cart_bloc.dart';

enum CartNotice { none, outOfStock, held }

class CartState extends Equatable {
  const CartState({
    this.items = const <CartItem>[],
    this.isWholesale = false,
    this.heldCarts = const <HeldCart>[],
    this.notice = CartNotice.none,
    this.noticeNonce = 0,
  });

  final List<CartItem> items;
  final bool isWholesale;
  final List<HeldCart> heldCarts;
  final CartNotice notice;
  final int noticeNonce;

  int get total => items.fold<int>(0, (int sum, CartItem i) => sum + i.subtotal);
  int get itemCount => items.length;
  int get totalUnits => items.fold<int>(0, (int sum, CartItem i) => sum + i.qty);

  /// Maximum allowed quantity for [item], accounting for sibling cart lines
  /// sharing the same [CartItem.productId]. Returns `null` when stock is unlimited.
  int? availableStockFor(CartItem item) {
    final int? maxStock = item.maxStock;
    if (maxStock == null) return null;
    final int otherQty = items
        .where(
          (CartItem i) =>
              i.productId == item.productId &&
              i.cartItemId != item.cartItemId,
        )
        .fold<int>(0, (int sum, CartItem i) => sum + i.qty);
    return math.max(1, maxStock - otherQty);
  }

  CartState copyWith({
    List<CartItem>? items,
    bool? isWholesale,
    List<HeldCart>? heldCarts,
    CartNotice? notice,
    int? noticeNonce,
  }) {
    return CartState(
      items: items ?? this.items,
      isWholesale: isWholesale ?? this.isWholesale,
      heldCarts: heldCarts ?? this.heldCarts,
      notice: notice ?? this.notice,
      noticeNonce: noticeNonce ?? this.noticeNonce,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        items,
        isWholesale,
        heldCarts,
        notice,
        noticeNonce,
      ];
}
