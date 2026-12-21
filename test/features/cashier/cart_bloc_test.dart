import 'package:flutter_test/flutter_test.dart';
import 'package:pos_app_mobile/core/database/app_database.dart';
import 'package:pos_app_mobile/features/cashier/data/repositories/cashier_repository_impl.dart';
import 'package:pos_app_mobile/features/cashier/presentation/bloc/cart_bloc.dart';
import 'package:pos_app_mobile/features/products/domain/entities/product.dart';

void main() {
  late AppDatabase db;
  late CashierRepositoryImpl repo;
  late CartBloc cartBloc;

  const Product rice = Product(
    id: 1,
    name: 'Beras 5kg',
    price: 75000,
    wholesalePrice: 70000,
    stock: 2,
    lowStockThreshold: 1,
    trackStock: true,
  );

  setUp(() {
    db = AppDatabase.inMemory();
    repo = CashierRepositoryImpl(db);
    cartBloc = CartBloc(repository: repo)..add(const CartStarted());
  });

  tearDown(() async {
    await cartBloc.close();
    await db.close();
  });

  test('separates regular and wholesale price lines and enforces stock limit',
      () async {
    cartBloc.add(const CartProductAdded(rice));
    cartBloc.add(const CartWholesaleToggled(true));
    cartBloc.add(const CartProductAdded(rice));
    cartBloc.add(const CartProductAdded(rice)); // exceeds stock=2

    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(cartBloc.state.items.length, 2);
    expect(cartBloc.state.total, 75000 + 70000);
    expect(cartBloc.state.notice, CartNotice.outOfStock);
  });

  test('persists held cart in SQLite and resumes cleanly', () async {
    cartBloc.add(const CartProductAdded(rice));
    await Future<void>.delayed(const Duration(milliseconds: 30));
    cartBloc.add(const CartHeld(note: 'Ibu Ani'));
    await Future<void>.delayed(const Duration(milliseconds: 80));

    expect(cartBloc.state.items, isEmpty);
    expect(cartBloc.state.heldCarts.length, 1);
    expect(cartBloc.state.heldCarts.first.note, 'Ibu Ani');

    final String heldId = cartBloc.state.heldCarts.first.id;
    cartBloc.add(CartResumed(heldId));
    await Future<void>.delayed(const Duration(milliseconds: 80));

    expect(cartBloc.state.items.length, 1);
    expect(cartBloc.state.heldCarts, isEmpty);
  });

  test('restores removed item at original index and respects stock limit',
      () async {
    cartBloc.add(const CartProductAdded(rice));
    cartBloc.add(
      const CartCustomItemAdded(name: 'Ongkir', price: 10000, qty: 1),
    );
    await Future<void>.delayed(const Duration(milliseconds: 40));

    final removed = cartBloc.state.items.first;
    expect(cartBloc.state.availableStockFor(removed), 2);

    cartBloc.add(CartItemRemoved(removed.cartItemId));
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(cartBloc.state.items.length, 1);

    cartBloc.add(CartItemRestored(removed, index: 0));
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(cartBloc.state.items.length, 2);
    expect(cartBloc.state.items.first.cartItemId, removed.cartItemId);
  });

  test(
      'CartProductDecremented decrements active line, falls back across wholesale mode, and deletes at 1',
      () async {
    // Add 2 regular units
    cartBloc.add(const CartProductAdded(rice));
    cartBloc.add(const CartProductAdded(rice));
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(cartBloc.state.items.single.qty, 2);

    // Toggle wholesale mode and decrement -> still decrements existing retail line
    cartBloc.add(const CartWholesaleToggled(true));
    cartBloc.add(const CartProductDecremented(rice));
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(cartBloc.state.items.single.qty, 1);

    // Decrement again at qty == 1 -> removes line cleanly
    cartBloc.add(const CartProductDecremented(rice));
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(cartBloc.state.items, isEmpty);

    // Extra decrement on empty cart is a safe no-op
    cartBloc.add(const CartProductDecremented(rice));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(cartBloc.state.items, isEmpty);
  });
}
