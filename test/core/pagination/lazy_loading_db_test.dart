import 'package:flutter_test/flutter_test.dart';
import 'package:pos_app_mobile/core/constants/app_constants.dart';
import 'package:pos_app_mobile/core/database/app_database.dart';
import 'package:pos_app_mobile/features/cashier/data/repositories/cashier_repository_impl.dart';
import 'package:pos_app_mobile/features/cashier/domain/entities/cart_item.dart';
import 'package:pos_app_mobile/features/cashier/presentation/bloc/catalog_bloc.dart';
import 'package:pos_app_mobile/features/debts/data/repositories/debt_repository_impl.dart';
import 'package:pos_app_mobile/features/debts/domain/entities/customer.dart';
import 'package:pos_app_mobile/features/debts/presentation/bloc/debts_bloc.dart';
import 'package:pos_app_mobile/features/history/presentation/bloc/history_bloc.dart';
import 'package:pos_app_mobile/features/products/data/repositories/product_repository_impl.dart';
import 'package:pos_app_mobile/features/products/domain/entities/product.dart';
import 'package:pos_app_mobile/features/products/presentation/bloc/products_bloc.dart';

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

  test('ProductsBloc and CatalogBloc lazy-load pages with LIMIT/OFFSET',
      () async {
    const int total = 60;
    for (int i = 1; i <= total; i++) {
      final String padded = i.toString().padLeft(2, '0');
      await productRepo.addProduct(
        ProductInput(
          name: 'Produk $padded',
          categoryId: i <= 35 ? 1 : 2,
          price: 1000 * i,
          wholesalePrice: 900 * i,
          stock: 10,
          lowStockThreshold: 2,
          trackStock: true,
        ),
      );
    }

    final ProductsBloc productsBloc = ProductsBloc(repository: productRepo);
    addTearDown(productsBloc.close);

    productsBloc.add(const ProductsStarted());
    await productsBloc.stream.firstWhere((ProductsState s) => !s.isLoading);

    expect(productsBloc.state.products.length, AppConstants.defaultPageSize);
    expect(productsBloc.state.hasMore, isTrue);

    // Load page 2
    productsBloc.add(const ProductsLoadMoreRequested());
    await productsBloc.stream.firstWhere(
      (ProductsState s) =>
          !s.isLoadingMore &&
          s.products.length == AppConstants.defaultPageSize * 2,
    );
    expect(productsBloc.state.hasMore, isTrue);

    // Load final page 3
    productsBloc.add(const ProductsLoadMoreRequested());
    await productsBloc.stream.firstWhere(
      (ProductsState s) => !s.isLoadingMore && s.products.length == total,
    );
    expect(productsBloc.state.hasMore, isFalse);
    expect(
      productsBloc.state.products.map((Product p) => p.id).toSet().length,
      total,
    );

    // CatalogBloc with category filter paginates 35 -> 25 + 10
    final CatalogBloc catalogBloc =
        CatalogBloc(productRepository: productRepo);
    addTearDown(catalogBloc.close);

    catalogBloc.add(const CatalogStarted());
    await catalogBloc.stream.firstWhere((CatalogState s) => !s.isLoading);
    expect(catalogBloc.state.products.length, AppConstants.defaultPageSize);
    expect(catalogBloc.state.hasMore, isTrue);

    catalogBloc.add(const CatalogCategorySelected(1));
    await catalogBloc.stream.firstWhere(
      (CatalogState s) =>
          s.activeCategoryId == 1 &&
          s.hasMore &&
          s.products.every((Product p) => p.categoryId == 1),
    );
    expect(catalogBloc.state.products.length, AppConstants.defaultPageSize);
    expect(catalogBloc.state.hasMore, isTrue);

    catalogBloc.add(const CatalogLoadMoreRequested());
    await catalogBloc.stream.firstWhere(
      (CatalogState s) => !s.isLoadingMore && s.products.length == 35,
    );
    expect(catalogBloc.state.hasMore, isFalse);
  });

  test('HistoryBloc paginates unified feed while keeping full period KPIs',
      () async {
    final Customer customer = (await debtRepo.addCustomer(
      name: 'Pelanggan Uji',
      phone: '08123',
    ))
        .dataOrNull!;

    // 30 cash checkouts (each Rp 10,000) + 5 debt checkouts (Rp 20,000, DP 5,000)
    // => 35 transactions + 5 debt_payments = 40 unified entries
    for (int i = 0; i < 30; i++) {
      await cashierRepo.createCashCheckout(
        total: 10000,
        payment: 10000,
        change: 0,
        items: const <CartItem>[
          CartItem(
            cartItemId: 'custom_a',
            productId: 'custom_a',
            name: 'Kopi Susu',
            price: 10000,
            qty: 1,
            isCustom: true,
          ),
        ],
      );
    }
    for (int i = 0; i < 5; i++) {
      await cashierRepo.createDebtCheckout(
        total: 20000,
        downPayment: 5000,
        customer: customer,
        items: const <CartItem>[
          CartItem(
            cartItemId: 'custom_b',
            productId: 'custom_b',
            name: 'Beras 5kg',
            price: 20000,
            qty: 1,
            isCustom: true,
          ),
        ],
      );
    }

    final HistoryBloc historyBloc = HistoryBloc(
      cashierRepository: cashierRepo,
      debtRepository: debtRepo,
    );
    addTearDown(historyBloc.close);

    historyBloc.add(const HistoryLoaded());
    await historyBloc.stream.firstWhere((HistoryState s) => !s.isLoading);

    // Page 1 loads only 25 entries, while KPIs reflect all 40 entries
    expect(historyBloc.state.visibleEntries.length, AppConstants.defaultPageSize);
    expect(historyBloc.state.hasMore, isTrue);
    expect(historyBloc.state.totalRevenue, 30 * 10000 + 5 * 5000);
    expect(historyBloc.state.remainingDebt, 5 * 15000);
    expect(historyBloc.state.largestTransaction, 20000);
    expect(historyBloc.state.bestSeller, 'Kopi Susu (30)');

    // Load page 2 -> remaining 15 entries (total 40)
    historyBloc.add(const HistoryLoadMoreRequested());
    await historyBloc.stream.firstWhere(
      (HistoryState s) => !s.isLoadingMore && s.visibleEntries.length == 40,
    );
    expect(historyBloc.state.hasMore, isFalse);

    // Filter to debt payments only -> 5 entries
    historyBloc.add(const HistoryFilterChanged(HistoryFeedFilter.debtPayment));
    await historyBloc.stream.firstWhere(
      (HistoryState s) =>
          !s.isLoading && s.filter == HistoryFeedFilter.debtPayment,
    );
    expect(historyBloc.state.visibleEntries.length, 5);
    expect(historyBloc.state.hasMore, isFalse);
  });

  test('DebtsBloc paginates customers while keeping full receivables overview',
      () async {
    for (int i = 1; i <= 32; i++) {
      final String padded = i.toString().padLeft(2, '0');
      final Customer c = (await debtRepo.addCustomer(
        name: 'Toko $padded',
        phone: '0810000$padded',
      ))
          .dataOrNull!;
      if (i <= 30) {
        await cashierRepo.createDebtCheckout(
          total: 10000,
          downPayment: 0,
          customer: c,
          items: const <CartItem>[
            CartItem(
              cartItemId: 'custom_d',
              productId: 'custom_d',
              name: 'Item Hutang',
              price: 10000,
              qty: 1,
              isCustom: true,
            ),
          ],
        );
      }
    }

    final DebtsBloc debtsBloc = DebtsBloc(repository: debtRepo);
    addTearDown(debtsBloc.close);

    debtsBloc.add(const DebtsStarted());
    await debtsBloc.stream.firstWhere((DebtsState s) => !s.isLoading);

    // Page 1 returns 25 customers, while overview sums all 30 debtors
    expect(debtsBloc.state.customers.length, AppConstants.defaultPageSize);
    expect(debtsBloc.state.hasMore, isTrue);
    expect(debtsBloc.state.resolvedTotalReceivables, 30 * 10000);
    expect(debtsBloc.state.resolvedActiveDebtCustomers, 30);

    // Load page 2 -> remaining 7 customers (total 32)
    debtsBloc.add(const DebtsLoadMoreRequested());
    await debtsBloc.stream.firstWhere(
      (DebtsState s) => !s.isLoadingMore && s.customers.length == 32,
    );
    expect(debtsBloc.state.hasMore, isFalse);

    // SQLite search filters accurately
    debtsBloc.add(const DebtsSearchChanged('Toko 32'));
    await debtsBloc.stream.firstWhere(
      (DebtsState s) => s.searchQuery == 'Toko 32' && s.customers.length == 1,
    );
    expect(debtsBloc.state.customers.first.customer.name, 'Toko 32');
    expect(debtsBloc.state.hasMore, isFalse);
  });
}
