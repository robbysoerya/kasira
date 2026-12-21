import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pos_app_mobile/core/constants/app_constants.dart';
import 'package:pos_app_mobile/core/database/app_database.dart';
import 'package:pos_app_mobile/core/theme/app_colors.dart';
import 'package:pos_app_mobile/core/theme/app_theme.dart';
import 'package:pos_app_mobile/features/cashier/data/repositories/cashier_repository_impl.dart';
import 'package:pos_app_mobile/features/cashier/presentation/bloc/cart_bloc.dart';
import 'package:pos_app_mobile/features/cashier/presentation/bloc/catalog_bloc.dart';
import 'package:pos_app_mobile/features/cashier/presentation/bloc/checkout_bloc.dart';
import 'package:pos_app_mobile/features/cashier/presentation/pages/cashier_page.dart';
import 'package:pos_app_mobile/features/categories/domain/entities/category.dart';
import 'package:pos_app_mobile/features/categories/presentation/bloc/categories_bloc.dart';
import 'package:pos_app_mobile/features/debts/domain/repositories/debt_repository.dart';
import 'package:pos_app_mobile/features/printer/presentation/bloc/printer_bloc.dart';
import 'package:pos_app_mobile/features/products/data/repositories/product_repository_impl.dart';
import 'package:pos_app_mobile/features/products/domain/entities/product.dart';
import 'package:pos_app_mobile/features/settings/domain/entities/app_settings.dart';
import 'package:pos_app_mobile/features/settings/domain/repositories/settings_repository.dart';
import 'package:pos_app_mobile/l10n/generated/app_localizations.dart';

class _MockCartBloc extends MockBloc<CartEvent, CartState>
    implements CartBloc {}

class _MockCheckoutBloc extends MockBloc<CheckoutEvent, CheckoutState>
    implements CheckoutBloc {}

class _MockCategoriesBloc extends MockBloc<CategoriesEvent, CategoriesState>
    implements CategoriesBloc {}

class _MockPrinterBloc extends MockBloc<PrinterEvent, PrinterState>
    implements PrinterBloc {}

class _MockDebtRepository extends Mock implements DebtRepository {}

class _MockSettingsRepository extends Mock implements SettingsRepository {}

void main() {
  testWidgets(
      'switching category resets catalog scroll to top and allows lazy loading',
      (WidgetTester tester) async {
    final AppDatabase db = AppDatabase.inMemory();
    final ProductRepositoryImpl productRepo = ProductRepositoryImpl(db);
    addTearDown(db.close);

    // 35 products in Category 1 (Minuman) and 35 products in Category 2 (Makanan)
    for (int i = 1; i <= 35; i++) {
      final String n = i.toString().padLeft(2, '0');
      await productRepo.addProduct(
        ProductInput(
          name: 'Minuman $n',
          categoryId: 1,
          price: 5000,
          wholesalePrice: 4500,
          stock: 10,
          lowStockThreshold: 2,
          trackStock: true,
        ),
      );
      await productRepo.addProduct(
        ProductInput(
          name: 'Makanan $n',
          categoryId: 2,
          price: 8000,
          wholesalePrice: 7000,
          stock: 10,
          lowStockThreshold: 2,
          trackStock: true,
        ),
      );
    }

    final CatalogBloc catalogBloc =
        CatalogBloc(productRepository: productRepo)..add(const CatalogStarted());
    addTearDown(catalogBloc.close);

    final _MockCartBloc cartBloc = _MockCartBloc();
    final _MockCheckoutBloc checkoutBloc = _MockCheckoutBloc();
    final _MockCategoriesBloc categoriesBloc = _MockCategoriesBloc();
    final _MockPrinterBloc printerBloc = _MockPrinterBloc();
    final _MockDebtRepository debtRepo = _MockDebtRepository();
    final _MockSettingsRepository settingsRepo = _MockSettingsRepository();

    when(() => settingsRepo.getSettings())
        .thenAnswer((_) async => const AppSettingsData());
    whenListen(
      cartBloc,
      const Stream<CartState>.empty(),
      initialState: const CartState(),
    );
    whenListen(
      checkoutBloc,
      const Stream<CheckoutState>.empty(),
      initialState: const CheckoutState(),
    );
    whenListen(
      categoriesBloc,
      const Stream<CategoriesState>.empty(),
      initialState: const CategoriesState(
        isLoading: false,
        categories: <Category>[
          Category(id: 1, name: 'minuman'),
          Category(id: 2, name: 'makanan'),
        ],
      ),
    );
    whenListen(
      printerBloc,
      const Stream<PrinterState>.empty(),
      initialState: const PrinterState(),
    );

    tester.view.physicalSize = const Size(400, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('id'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MultiBlocProvider(
          providers: <BlocProvider<dynamic>>[
            BlocProvider<CatalogBloc>.value(value: catalogBloc),
            BlocProvider<CartBloc>.value(value: cartBloc),
            BlocProvider<CheckoutBloc>.value(value: checkoutBloc),
            BlocProvider<CategoriesBloc>.value(value: categoriesBloc),
            BlocProvider<PrinterBloc>.value(value: printerBloc),
          ],
          child: CashierPage(
            debtRepository: debtRepo,
            settingsRepository: settingsRepo,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Select Category 1 (Minuman) and scroll down deep into the grid
    await tester.tap(find.text('Minuman'));
    await tester.pumpAndSettle();
    expect(catalogBloc.state.products.length, AppConstants.defaultPageSize);

    final Finder gridFinder = find.byType(CustomScrollView);
    await tester.drag(gridFinder, const Offset(0, -1500));
    await tester.pumpAndSettle();

    final ScrollableState scrollable = tester.state<ScrollableState>(
      find.descendant(of: gridFinder, matching: find.byType(Scrollable)),
    );
    expect(scrollable.position.pixels, greaterThan(0));

    // Switch to Category 2 (Makanan) -> scroll MUST reset to 0.0 (top)
    await tester.drag(find.byType(ListView).first, const Offset(-120, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Makanan'));
    await tester.pumpAndSettle();

    expect(scrollable.position.pixels, 0.0);
    expect(catalogBloc.state.products.length, AppConstants.defaultPageSize);
    expect(catalogBloc.state.hasMore, isTrue);

    // Scrolling down in Category 2 immediately lazy-loads the rest (35 items)
    await tester.drag(gridFinder, const Offset(0, -2500));
    await tester.pumpAndSettle();
    expect(catalogBloc.state.products.length, 35);
    expect(catalogBloc.state.hasMore, isFalse);
  });

  testWidgets(
      'category picker sheet searches large category lists and bubbles selection',
      (WidgetTester tester) async {
    final AppDatabase db = AppDatabase.inMemory();
    final ProductRepositoryImpl productRepo = ProductRepositoryImpl(db);
    addTearDown(db.close);

    final List<Category> manyCategories = List<Category>.generate(
      30,
      (int i) => Category(id: i + 1, name: 'kategori ${i + 1}'),
    );
    await productRepo.addProduct(
      const ProductInput(
        name: 'Produk Khusus 28',
        categoryId: 28,
        price: 12000,
        wholesalePrice: 11000,
        stock: 5,
        lowStockThreshold: 1,
        trackStock: true,
      ),
    );

    final CatalogBloc catalogBloc =
        CatalogBloc(productRepository: productRepo)..add(const CatalogStarted());
    addTearDown(catalogBloc.close);

    final _MockCartBloc cartBloc = _MockCartBloc();
    final _MockCheckoutBloc checkoutBloc = _MockCheckoutBloc();
    final _MockCategoriesBloc categoriesBloc = _MockCategoriesBloc();
    final _MockPrinterBloc printerBloc = _MockPrinterBloc();
    final _MockDebtRepository debtRepo = _MockDebtRepository();
    final _MockSettingsRepository settingsRepo = _MockSettingsRepository();

    when(() => settingsRepo.getSettings())
        .thenAnswer((_) async => const AppSettingsData());
    whenListen(
      cartBloc,
      const Stream<CartState>.empty(),
      initialState: const CartState(),
    );
    whenListen(
      checkoutBloc,
      const Stream<CheckoutState>.empty(),
      initialState: const CheckoutState(),
    );
    whenListen(
      categoriesBloc,
      const Stream<CategoriesState>.empty(),
      initialState: CategoriesState(
        isLoading: false,
        categories: manyCategories,
      ),
    );
    whenListen(
      printerBloc,
      const Stream<PrinterState>.empty(),
      initialState: const PrinterState(),
    );

    tester.view.physicalSize = const Size(400, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('id'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MultiBlocProvider(
          providers: <BlocProvider<dynamic>>[
            BlocProvider<CatalogBloc>.value(value: catalogBloc),
            BlocProvider<CartBloc>.value(value: cartBloc),
            BlocProvider<CheckoutBloc>.value(value: checkoutBloc),
            BlocProvider<CategoriesBloc>.value(value: categoriesBloc),
            BlocProvider<PrinterBloc>.value(value: printerBloc),
          ],
          child: CashierPage(
            debtRepository: debtRepo,
            settingsRepository: settingsRepo,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Open searchable category picker sheet
    await tester.tap(find.byIcon(Icons.grid_view_rounded));
    await tester.pumpAndSettle();

    // Filter 30 categories down to Kategori 28
    await tester.enterText(find.byType(TextField).last, '28');
    await tester.pump(AppConstants.searchDebounceDuration);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kategori 28'));
    await tester.pumpAndSettle();

    // Category 28 is active, filtered, and bubbled right into view on the bar
    expect(catalogBloc.state.activeCategoryId, 28);
    expect(find.text('Kategori 28'), findsOneWidget);
    expect(find.text('Produk Khusus 28'), findsOneWidget);

    // 1-tap clear icon on active pill returns to All
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(catalogBloc.state.activeCategoryId, isNull);
  });

  testWidgets(
      'product card quick-decrement pill removes accidental tap in 1 tap without opening cart',
      (WidgetTester tester) async {
    final AppDatabase db = AppDatabase.inMemory();
    final ProductRepositoryImpl productRepo = ProductRepositoryImpl(db);
    final CashierRepositoryImpl cashierRepo = CashierRepositoryImpl(db);
    addTearDown(db.close);

    await productRepo.addProduct(
      const ProductInput(
        name: 'Kopi Susu',
        price: 15000,
        wholesalePrice: 13000,
        stock: 10,
        lowStockThreshold: 2,
        trackStock: true,
      ),
    );

    final CatalogBloc catalogBloc =
        CatalogBloc(productRepository: productRepo)..add(const CatalogStarted());
    final CartBloc cartBloc = CartBloc(repository: cashierRepo)
      ..add(const CartStarted());
    addTearDown(() async {
      await catalogBloc.close();
      await cartBloc.close();
    });

    final _MockCheckoutBloc checkoutBloc = _MockCheckoutBloc();
    final _MockCategoriesBloc categoriesBloc = _MockCategoriesBloc();
    final _MockPrinterBloc printerBloc = _MockPrinterBloc();
    final _MockDebtRepository debtRepo = _MockDebtRepository();
    final _MockSettingsRepository settingsRepo = _MockSettingsRepository();

    when(() => settingsRepo.getSettings())
        .thenAnswer((_) async => const AppSettingsData());
    whenListen(
      checkoutBloc,
      const Stream<CheckoutState>.empty(),
      initialState: const CheckoutState(),
    );
    whenListen(
      categoriesBloc,
      const Stream<CategoriesState>.empty(),
      initialState: const CategoriesState(isLoading: false),
    );
    whenListen(
      printerBloc,
      const Stream<PrinterState>.empty(),
      initialState: const PrinterState(),
    );

    tester.view.physicalSize = const Size(390, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('id'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MultiBlocProvider(
          providers: <BlocProvider<dynamic>>[
            BlocProvider<CatalogBloc>.value(value: catalogBloc),
            BlocProvider<CartBloc>.value(value: cartBloc),
            BlocProvider<CheckoutBloc>.value(value: checkoutBloc),
            BlocProvider<CategoriesBloc>.value(value: categoriesBloc),
            BlocProvider<PrinterBloc>.value(value: printerBloc),
          ],
          child: CashierPage(
            debtRepository: debtRepo,
            settingsRepository: settingsRepo,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap product card once -> added to cart with red trash quick-remove pill
    await tester.tap(find.text('Kopi Susu'));
    await tester.pumpAndSettle();
    expect(cartBloc.state.totalUnits, 1);
    final Finder deleteIconFinder = find.byIcon(Icons.delete_outline_rounded);
    expect(deleteIconFinder, findsOneWidget);
    expect(tester.widget<Icon>(deleteIconFinder).color, AppColors.danger);

    // Tap card body again -> qty 2 with minus icon
    await tester.tap(find.text('Kopi Susu'));
    await tester.pumpAndSettle();
    expect(cartBloc.state.totalUnits, 2);
    expect(find.byIcon(Icons.remove_rounded), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);

    // Tap minus pill -> decrements to 1 (does NOT trigger card +1)
    await tester.tap(find.byIcon(Icons.remove_rounded));
    await tester.pumpAndSettle();
    expect(cartBloc.state.totalUnits, 1);
    expect(find.byIcon(Icons.delete_outline_rounded), findsOneWidget);

    // Tap trash pill at qty 1 -> removes product completely without opening cart
    await tester.tap(find.byIcon(Icons.delete_outline_rounded));
    await tester.pumpAndSettle();
    expect(cartBloc.state.items, isEmpty);
    expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
  });
}
