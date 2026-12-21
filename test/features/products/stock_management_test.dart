import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pos_app_mobile/core/database/app_database.dart';
import 'package:pos_app_mobile/core/theme/app_theme.dart';
import 'package:pos_app_mobile/features/categories/presentation/bloc/categories_bloc.dart';
import 'package:pos_app_mobile/features/products/data/repositories/product_repository_impl.dart';
import 'package:pos_app_mobile/features/products/domain/entities/product.dart';
import 'package:pos_app_mobile/features/products/presentation/bloc/products_bloc.dart';
import 'package:pos_app_mobile/features/products/presentation/pages/products_page.dart';
import 'package:pos_app_mobile/features/products/presentation/widgets/stock_sheets.dart';
import 'package:pos_app_mobile/l10n/generated/app_localizations.dart';

class _MockProductsBloc extends MockBloc<ProductsEvent, ProductsState>
    implements ProductsBloc {}

class _MockCategoriesBloc extends MockBloc<CategoriesEvent, CategoriesState>
    implements CategoriesBloc {}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
    registerFallbackValue(const ProductsStarted());
  });

  group('ProductRepository stock filters, opname & ledger (SQLite)', () {
    late AppDatabase db;
    late ProductRepositoryImpl repo;

    setUp(() {
      db = AppDatabase.inMemory();
      repo = ProductRepositoryImpl(db);
    });

    tearDown(() async {
      await db.close();
    });

    test(
      'filters lowStock & outOfStock accurately and computes health counts',
      () async {
        await repo.addProduct(
          const ProductInput(
            name: 'Gula Pasir',
            price: 16000,
            wholesalePrice: 15000,
            stock: 20,
            lowStockThreshold: 5,
            trackStock: true,
          ),
        );
        await repo.addProduct(
          const ProductInput(
            name: 'Minyak 1L',
            price: 18000,
            wholesalePrice: 17000,
            stock: 3,
            lowStockThreshold: 5,
            trackStock: true,
          ),
        );
        await repo.addProduct(
          const ProductInput(
            name: 'Tepung Terigu',
            price: 12000,
            wholesalePrice: 11000,
            stock: 0,
            lowStockThreshold: 4,
            trackStock: true,
          ),
        );
        await repo.addProduct(
          const ProductInput(
            name: 'Jasa Bungkus (Tanpa Stok)',
            price: 2000,
            wholesalePrice: 2000,
            stock: 0,
            lowStockThreshold: 0,
            trackStock: false,
          ),
        );

        final StockHealthSummary health = await repo.getStockHealthSummary();
        expect(health.lowStockCount, 2);
        expect(health.outOfStockCount, 1);

        final lowPage = await repo.getFilteredPage(
          stockFilter: ProductStockFilter.lowStock,
        );
        expect(
          lowPage.items.map((Product p) => p.name).toList(),
          <String>['Tepung Terigu', 'Minyak 1L'],
        );

        final outPage = await repo.getFilteredPage(
          stockFilter: ProductStockFilter.outOfStock,
        );
        expect(
          outPage.items.map((Product p) => p.name).toList(),
          <String>['Tepung Terigu'],
        );
      },
    );

    test(
      'submitStockAdjustment records restock, clamped deduct, and opname ledger entries',
      () async {
        final Product product = (await repo.addProduct(
          const ProductInput(
            name: 'Kopi Sachet',
            price: 2500,
            wholesalePrice: 2000,
            stock: 5,
            lowStockThreshold: 3,
            trackStock: true,
          ),
        ))
            .dataOrNull!;

        // 1. Restock +10 -> 15
        final restockRes = await repo.submitStockAdjustment(
          productId: product.id,
          mode: StockAdjustmentMode.restock,
          quantity: 10,
          note: 'Kulakan pagi',
        );
        expect(restockRes.dataOrNull, 15);
        await Future<void>.delayed(const Duration(milliseconds: 5));

        // 2. Deduct 20 from 15 -> clamps to 0, records applied delta -15
        final deductRes = await repo.submitStockAdjustment(
          productId: product.id,
          mode: StockAdjustmentMode.deduct,
          quantity: 20,
          note: 'Rusak basah',
        );
        expect(deductRes.dataOrNull, 0);
        await Future<void>.delayed(const Duration(milliseconds: 5));

        // 3. Deduct again when stock is already 0 -> ValidationFailure
        final emptyDeduct = await repo.submitStockAdjustment(
          productId: product.id,
          mode: StockAdjustmentMode.deduct,
          quantity: 1,
        );
        expect(emptyDeduct.isFailure, isTrue);

        // 4. Inline -1 at 0 stock should not insert a bogus movement row
        await repo.adjustStock(
          productId: product.id,
          delta: -1,
          reason: 'deduct',
        );

        // 5. Opname set exact to 12 -> +12
        final opnameRes = await repo.submitStockAdjustment(
          productId: product.id,
          mode: StockAdjustmentMode.setExact,
          quantity: 12,
          note: 'Cek rak sore',
        );
        expect(opnameRes.dataOrNull, 12);

        final Product updated = (await repo.getById(product.id))!;
        expect(updated.stock, 12);

        final List<StockMovementRecord> movements =
            await repo.getStockMovements(product.id);
        expect(movements.length, 3);

        // Ordered newest-first
        expect(movements[0].kind, StockMovementKind.opname);
        expect(movements[0].delta, 12);
        expect(movements[0].note, 'Cek rak sore');

        expect(movements[1].kind, StockMovementKind.deduct);
        expect(movements[1].delta, -15);
        expect(movements[1].note, 'Rusak basah');

        expect(movements[2].kind, StockMovementKind.restock);
        expect(movements[2].delta, 10);
        expect(movements[2].note, 'Kulakan pagi');
      },
    );
  });

  group('Stock UI widgets', () {
    testWidgets(
      'ProductsPage filter pills dispatch ProductsStockFilterChanged and show counts',
      (WidgetTester tester) async {
        final _MockProductsBloc productsBloc = _MockProductsBloc();
        final _MockCategoriesBloc categoriesBloc = _MockCategoriesBloc();

        whenListen(
          productsBloc,
          const Stream<ProductsState>.empty(),
          initialState: const ProductsState(
            isLoading: false,
            lowStockCount: 4,
            outOfStockCount: 2,
            stockFilter: ProductStockFilter.lowStock,
            products: <Product>[],
          ),
        );
        whenListen(
          categoriesBloc,
          const Stream<CategoriesState>.empty(),
          initialState: const CategoriesState(isLoading: false),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MultiBlocProvider(
              providers: <BlocProvider<dynamic>>[
                BlocProvider<ProductsBloc>.value(value: productsBloc),
                BlocProvider<CategoriesBloc>.value(value: categoriesBloc),
              ],
              child: const ProductsPage(),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Stok Menipis'), findsOneWidget);
        expect(find.text('4'), findsOneWidget);
        expect(find.text('Habis'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(find.text('Reset Filter'), findsOneWidget);

        await tester.tap(find.text('Habis'));
        await tester.pump();
        verify(
          () => productsBloc.add(
            const ProductsStockFilterChanged(ProductStockFilter.outOfStock),
          ),
        ).called(1);

        await tester.tap(find.text('Reset Filter'));
        await tester.pump();
        verify(
          () => productsBloc.add(
            const ProductsStockFilterChanged(ProductStockFilter.all),
          ),
        ).called(1);
      },
    );

    testWidgets(
      'StockAdjustSheet updates live preview via presets and returns StockAdjustmentInput',
      (WidgetTester tester) async {
        const Product product = Product(
          id: 7,
          name: 'Indomie Goreng',
          price: 3500,
          wholesalePrice: 3200,
          stock: 12,
          lowStockThreshold: 5,
          trackStock: true,
        );
        StockAdjustmentInput? result;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (BuildContext context) => ElevatedButton(
                  onPressed: () async {
                    result = await StockAdjustSheet.show(
                      context,
                      product: product,
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('+24'));
        await tester.pump();
        expect(find.text('12 → 36 (+24)'), findsOneWidget);

        await tester.enterText(find.byType(TextField).last, 'Supplier A');
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        expect(result, isNotNull);
        expect(result!.mode, StockAdjustmentMode.restock);
        expect(result!.quantity, 24);
        expect(result!.note, 'Supplier A');
      },
    );

    testWidgets(
      'StockMovementHistorySheet displays formatted movement ledger entries',
      (WidgetTester tester) async {
        const Product product = Product(
          id: 7,
          name: 'Indomie Goreng',
          price: 3500,
          wholesalePrice: 3200,
          stock: 34,
          lowStockThreshold: 5,
          trackStock: true,
        );
        final DateTime ts = DateTime(2026, 12, 17, 10, 15);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: StockMovementHistorySheet(
                product: product,
                loadMovements: () async => <StockMovementRecord>[
                  StockMovementRecord(
                    id: 2,
                    productId: 7,
                    delta: -2,
                    rawReason: 'sale',
                    kind: StockMovementKind.sale,
                    note: '',
                    createdAt: ts,
                    transactionId: 42,
                  ),
                  StockMovementRecord(
                    id: 1,
                    productId: 7,
                    delta: 24,
                    rawReason: 'restock: Kulakan pagi',
                    kind: StockMovementKind.restock,
                    note: 'Kulakan pagi',
                    createdAt: ts.subtract(const Duration(hours: 1)),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Penjualan'), findsOneWidget);
        expect(find.text('-2'), findsOneWidget);
        expect(find.textContaining('#000042'), findsOneWidget);
        expect(find.text('Restok'), findsOneWidget);
        expect(find.text('+24'), findsOneWidget);
        expect(find.textContaining('Kulakan pagi'), findsOneWidget);
      },
    );
  });
}
