import 'package:flutter_test/flutter_test.dart';
import 'package:pos_app_mobile/core/database/app_database.dart';
import 'package:pos_app_mobile/features/cashier/data/repositories/cashier_repository_impl.dart';
import 'package:pos_app_mobile/features/cashier/domain/entities/cart_item.dart';
import 'package:pos_app_mobile/features/cashier/presentation/bloc/checkout_bloc.dart';
import 'package:pos_app_mobile/features/debts/data/repositories/debt_repository_impl.dart';
import 'package:pos_app_mobile/features/debts/domain/entities/customer.dart';
import 'package:pos_app_mobile/features/products/data/repositories/product_repository_impl.dart';
import 'package:pos_app_mobile/features/products/domain/entities/product.dart';

void main() {
  late AppDatabase db;
  late ProductRepositoryImpl productRepo;
  late CashierRepositoryImpl cashierRepo;
  late DebtRepositoryImpl debtRepo;

  setUp(() {
    db = AppDatabase.inMemory();
    productRepo = ProductRepositoryImpl(db);
    cashierRepo = CashierRepositoryImpl(db);
    debtRepo = DebtRepositoryImpl(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('cash checkout deducts tracked stock and skips custom items', () async {
    final Product product = (await productRepo.addProduct(
      const ProductInput(
        name: 'Gula 1kg',
        price: 16000,
        wholesalePrice: 15000,
        stock: 10,
        lowStockThreshold: 2,
        trackStock: true,
      ),
    ))
        .dataOrNull!;

    final result = await cashierRepo.createCashCheckout(
      total: 37000,
      payment: 50000,
      change: 13000,
      items: <CartItem>[
        CartItem(
          cartItemId: '${product.id}_16000',
          productId: '${product.id}',
          name: product.name,
          price: 16000,
          qty: 2,
          maxStock: 10,
        ),
        const CartItem(
          cartItemId: 'custom_1',
          productId: 'custom_1',
          name: 'Kemiri 3ons',
          price: 5000,
          qty: 1,
          isCustom: true,
        ),
      ],
    );

    expect(result.isSuccess, isTrue);
    final Product updated = (await productRepo.getById(product.id))!;
    expect(updated.stock, 8);
  });

  test('FIFO bulk debt payment allocates oldest debt first', () async {
    final Customer customer = (await debtRepo.addCustomer(
      name: 'Pak Budi',
      phone: '08123456789',
    ))
        .dataOrNull!;

    // First (older) debt: 50,000 with 10,000 DP -> remaining 40,000
    await cashierRepo.createDebtCheckout(
      total: 50000,
      downPayment: 10000,
      customer: customer,
      items: const <CartItem>[
        CartItem(
          cartItemId: 'custom_1',
          productId: 'custom_1',
          name: 'Order 1',
          price: 50000,
          qty: 1,
          isCustom: true,
        ),
      ],
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));

    // Second (newer) debt: 30,000 with 0 DP -> remaining 30,000
    await cashierRepo.createDebtCheckout(
      total: 30000,
      downPayment: 0,
      customer: customer,
      items: const <CartItem>[
        CartItem(
          cartItemId: 'custom_2',
          productId: 'custom_2',
          name: 'Order 2',
          price: 30000,
          qty: 1,
          isCustom: true,
        ),
      ],
    );

    final List<Debt> debtsBefore =
        await debtRepo.watchCustomerDebtsWithPayments(customer.id).first;
    expect(debtsBefore.length, 2);

    // Pay 55,000 -> settles older debt (40,000 -> paid) and 15,000 into newer debt (partial)
    final payResult = await debtRepo.recordBulkFifoPayment(
      unpaidDebts: debtsBefore,
      amount: 55000,
      note: 'Transfer BCA',
    );
    expect(payResult.isSuccess, isTrue);

    final List<Debt> debtsAfter =
        await debtRepo.watchCustomerDebtsWithPayments(customer.id).first;
    debtsAfter.sort((Debt a, Debt b) => a.createdAt.compareTo(b.createdAt));

    expect(debtsAfter[0].status, DebtStatus.paid);
    expect(debtsAfter[0].remainingAmount, 0);
    expect(debtsAfter[1].status, DebtStatus.partial);
    expect(debtsAfter[1].paidAmount, 15000);
    expect(debtsAfter[1].remainingAmount, 15000);
  });

  test('CheckoutBloc ignores leading 0 and 000 on empty numpad input',
      () async {
    final CheckoutBloc checkoutBloc = CheckoutBloc(repository: cashierRepo);
    addTearDown(checkoutBloc.close);

    checkoutBloc.add(const CheckoutNumpadKeyPressed('000'));
    checkoutBloc.add(const CheckoutNumpadKeyPressed('0'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(checkoutBloc.state.paymentInput, '0');
    expect(checkoutBloc.state.paymentAmount, 0);

    checkoutBloc.add(const CheckoutNumpadKeyPressed('5'));
    checkoutBloc.add(const CheckoutNumpadKeyPressed('000'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(checkoutBloc.state.paymentInput, '5000');
    expect(checkoutBloc.state.paymentAmount, 5000);
  });
}
