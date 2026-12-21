import 'dart:async';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/formatting/formatters.dart';
import '../../../products/domain/entities/product.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/repositories/cashier_repository.dart';

part 'cart_event.dart';
part 'cart_state.dart';

class CartBloc extends Bloc<CartEvent, CartState> {
  CartBloc({required this._repository})
      : super(const CartState()) {
    on<CartStarted>(_onStarted);
    on<CartWholesaleToggled>(_onWholesaleToggled);
    on<CartProductAdded>(_onProductAdded);
    on<CartProductDecremented>(_onProductDecremented);
    on<CartCustomItemAdded>(_onCustomItemAdded);
    on<CartItemQuantityUpdated>(_onQuantityUpdated);
    on<CartItemRemoved>(_onItemRemoved);
    on<CartItemRestored>(_onItemRestored);
    on<CartCleared>(_onCleared);
    on<CartHeld>(_onHeld);
    on<CartResumed>(_onResumed);
    on<CartHeldDeleted>(_onHeldDeleted);
    on<_HeldCartsUpdated>(_onHeldCartsUpdated);
  }

  final CashierRepository _repository;
  StreamSubscription<List<HeldCart>>? _heldSub;

  void _onStarted(CartStarted event, Emitter<CartState> emit) {
    unawaited(_heldSub?.cancel());
    _heldSub = _repository.watchHeldCarts().listen(
          (List<HeldCart> carts) => add(_HeldCartsUpdated(carts)),
        );
  }

  void _onHeldCartsUpdated(_HeldCartsUpdated event, Emitter<CartState> emit) {
    emit(state.copyWith(heldCarts: event.heldCarts));
  }

  void _onWholesaleToggled(
    CartWholesaleToggled event,
    Emitter<CartState> emit,
  ) {
    emit(state.copyWith(isWholesale: event.isWholesale));
  }

  void _onProductAdded(CartProductAdded event, Emitter<CartState> emit) {
    final Product product = event.product;
    final int appliedPrice =
        product.effectivePrice(isWholesale: state.isWholesale);
    final String productIdStr = product.id.toString();
    final String cartItemId = '${product.id}_$appliedPrice';

    final int currentProductQty = state.items
        .where((CartItem i) => i.productId == productIdStr)
        .fold<int>(0, (int sum, CartItem i) => sum + i.qty);

    if (product.trackStock &&
        (product.stock <= 0 || currentProductQty >= product.stock)) {
      emit(
        state.copyWith(
          notice: CartNotice.outOfStock,
          noticeNonce: state.noticeNonce + 1,
        ),
      );
      return;
    }

    final int existingIndex =
        state.items.indexWhere((CartItem i) => i.cartItemId == cartItemId);
    if (existingIndex != -1) {
      final List<CartItem> updated = List<CartItem>.of(state.items);
      final CartItem existing = updated[existingIndex];
      updated[existingIndex] = existing.copyWith(qty: existing.qty + 1);
      emit(state.copyWith(items: List<CartItem>.unmodifiable(updated)));
      return;
    }

    final CartItem nextItem = CartItem(
      cartItemId: cartItemId,
      productId: productIdStr,
      name: product.name,
      price: appliedPrice,
      qty: 1,
      categoryId: product.categoryId,
      maxStock: product.trackStock ? product.stock : null,
    );
    emit(
      state.copyWith(
        items: List<CartItem>.unmodifiable(<CartItem>[...state.items, nextItem]),
      ),
    );
  }

  void _onProductDecremented(
    CartProductDecremented event,
    Emitter<CartState> emit,
  ) {
    final Product product = event.product;
    final int appliedPrice =
        product.effectivePrice(isWholesale: state.isWholesale);
    final String preferredCartItemId = '${product.id}_$appliedPrice';
    final String productIdStr = product.id.toString();

    int index = state.items.indexWhere(
      (CartItem i) => !i.isCustom && i.cartItemId == preferredCartItemId,
    );
    if (index == -1) {
      index = state.items.lastIndexWhere(
        (CartItem i) => !i.isCustom && i.productId == productIdStr,
      );
    }
    if (index == -1) return;

    final List<CartItem> updated = List<CartItem>.of(state.items);
    final CartItem target = updated[index];
    if (target.qty <= 1) {
      updated.removeAt(index);
    } else {
      updated[index] = target.copyWith(qty: target.qty - 1);
    }
    emit(state.copyWith(items: List<CartItem>.unmodifiable(updated)));
  }

  void _onCustomItemAdded(
    CartCustomItemAdded event,
    Emitter<CartState> emit,
  ) {
    final String cleanName = event.name.trim();
    if (cleanName.isEmpty || event.price <= 0 || event.qty <= 0) return;

    final String tempId =
        '${AppConstants.customProductIdPrefix}${DateTime.now().microsecondsSinceEpoch}';
    final CartItem item = CartItem(
      cartItemId: tempId,
      productId: tempId,
      name: cleanName,
      price: event.price,
      qty: event.qty,
      isCustom: true,
    );
    emit(
      state.copyWith(
        items: List<CartItem>.unmodifiable(<CartItem>[...state.items, item]),
      ),
    );
  }

  void _onQuantityUpdated(
    CartItemQuantityUpdated event,
    Emitter<CartState> emit,
  ) {
    final int index =
        state.items.indexWhere((CartItem i) => i.cartItemId == event.cartItemId);
    if (index == -1) return;

    final CartItem target = state.items[index];
    final int? availableStock = state.availableStockFor(target);
    final int clampedQty = availableStock == null
        ? math.max(1, event.qty)
        : event.qty.clamp(1, availableStock);

    final List<CartItem> updated = List<CartItem>.of(state.items);
    updated[index] = target.copyWith(qty: clampedQty);
    emit(state.copyWith(items: List<CartItem>.unmodifiable(updated)));
  }

  void _onItemRemoved(CartItemRemoved event, Emitter<CartState> emit) {
    emit(
      state.copyWith(
        items: state.items
            .where((CartItem i) => i.cartItemId != event.cartItemId)
            .toList(growable: false),
      ),
    );
  }

  void _onItemRestored(CartItemRestored event, Emitter<CartState> emit) {
    final List<CartItem> updated = List<CartItem>.of(state.items);
    final int existingIndex = updated
        .indexWhere((CartItem i) => i.cartItemId == event.item.cartItemId);

    if (existingIndex != -1) {
      final CartItem existing = updated[existingIndex];
      final int? availableStock = state.availableStockFor(existing);
      final int mergedQty = existing.qty + event.item.qty;
      final int clampedQty = availableStock == null
          ? math.max(1, mergedQty)
          : mergedQty.clamp(1, availableStock);
      updated[existingIndex] = existing.copyWith(qty: clampedQty);
    } else {
      final int? maxStock = event.item.maxStock;
      final int otherQty = state.items
          .where((CartItem i) => i.productId == event.item.productId)
          .fold<int>(0, (int sum, CartItem i) => sum + i.qty);
      if (maxStock != null && otherQty >= maxStock) {
        emit(
          state.copyWith(
            notice: CartNotice.outOfStock,
            noticeNonce: state.noticeNonce + 1,
          ),
        );
        return;
      }
      final int clampedQty = maxStock == null
          ? math.max(1, event.item.qty)
          : event.item.qty.clamp(1, math.max(1, maxStock - otherQty));
      final int insertAt =
          (event.index ?? updated.length).clamp(0, updated.length);
      updated.insert(insertAt, event.item.copyWith(qty: clampedQty));
    }

    emit(state.copyWith(items: List<CartItem>.unmodifiable(updated)));
  }

  void _onCleared(CartCleared event, Emitter<CartState> emit) {
    emit(state.copyWith(items: const <CartItem>[], isWholesale: false));
  }

  Future<void> _onHeld(CartHeld event, Emitter<CartState> emit) async {
    if (state.items.isEmpty) return;
    final DateTime now = DateTime.now();
    final String note = event.note.trim().isEmpty
        ? 'Transaksi Tertahan (${AppFormatters.receiptTime(now)})'
        : event.note.trim();

    final HeldCart held = HeldCart(
      id: now.microsecondsSinceEpoch.toString(),
      note: note,
      isWholesale: state.isWholesale,
      items: state.items,
      createdAt: now,
    );
    await _repository.saveHeldCart(held);
    emit(
      state.copyWith(
        items: const <CartItem>[],
        isWholesale: false,
        notice: CartNotice.held,
        noticeNonce: state.noticeNonce + 1,
      ),
    );
  }

  Future<void> _onResumed(CartResumed event, Emitter<CartState> emit) async {
    final HeldCart? target = state.heldCarts
        .where((HeldCart c) => c.id == event.heldCartId)
        .firstOrNull;
    if (target == null) return;

    await _repository.deleteHeldCart(target.id);
    emit(
      state.copyWith(
        items: target.items,
        isWholesale: target.isWholesale,
      ),
    );
  }

  Future<void> _onHeldDeleted(
    CartHeldDeleted event,
    Emitter<CartState> emit,
  ) async {
    await _repository.deleteHeldCart(event.heldCartId);
  }

  @override
  Future<void> close() async {
    await _heldSub?.cancel();
    return super.close();
  }
}
