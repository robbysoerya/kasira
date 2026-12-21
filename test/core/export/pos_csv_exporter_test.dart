import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pos_app_mobile/core/database/app_database.dart';
import 'package:pos_app_mobile/core/export/pos_csv_exporter.dart';
import 'package:pos_app_mobile/core/theme/app_theme.dart';
import 'package:pos_app_mobile/features/cashier/data/repositories/cashier_repository_impl.dart';
import 'package:pos_app_mobile/features/cashier/domain/entities/cart_item.dart';
import 'package:pos_app_mobile/features/categories/domain/entities/category.dart';
import 'package:pos_app_mobile/features/categories/presentation/bloc/categories_bloc.dart';
import 'package:pos_app_mobile/features/debts/data/repositories/debt_repository_impl.dart';
import 'package:pos_app_mobile/features/debts/domain/entities/customer.dart';
import 'package:pos_app_mobile/features/history/presentation/bloc/history_bloc.dart';
import 'package:pos_app_mobile/features/history/presentation/pages/history_page.dart';
import 'package:pos_app_mobile/features/printer/domain/entities/printer_device.dart';
import 'package:pos_app_mobile/features/products/domain/entities/product.dart';
import 'package:pos_app_mobile/features/products/presentation/bloc/products_bloc.dart';
import 'package:pos_app_mobile/features/products/presentation/pages/products_page.dart';
import 'package:pos_app_mobile/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:pos_app_mobile/l10n/generated/app_localizations.dart';

class _MockProductsBloc extends MockBloc<ProductsEvent, ProductsState>
    implements ProductsBloc {}

class _MockCategoriesBloc extends MockBloc<CategoriesEvent, CategoriesState>
    implements CategoriesBloc {}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  group('PosCsvExporter formatting & security', () {
    test('escapes commas, quotes, newlines, and neutralizes formula injection',
        () {
      expect(PosCsvExporter.escapeTextCell('Gula, 1kg'), '"Gula, 1kg"');
      expect(PosCsvExporter.escapeTextCell('Teh "Cap" Botol'), '"Teh ""Cap"" Botol"');
      expect(PosCsvExporter.escapeTextCell('=SUM(A1:A2)'), "'=SUM(A1:A2)");
      expect(PosCsvExporter.escapeTextCell('+cmd'), "'+cmd");
      expect(PosCsvExporter.escapeTextCell('@evil'), "'@evil");
      expect(PosCsvExporter.formatIntCell(50000), '50000');
    });

    test('builds sales CSV with UTF-8 BOM, items, customers, and repayments', () {
      final DateTime t1 = DateTime(2026, 12, 17, 9, 0);
      final DateTime t2 = DateTime(2026, 12, 17, 10, 30);

      final String csv = PosCsvExporter.buildSalesCsv(
        transactions: <TransactionRecord>[
          TransactionRecord(
            id: 5,
            createdAt: t1,
            total: 32000,
            payment: 50000,
            change: 18000,
            itemCount: 2,
            paymentType: PaymentMethodType.cash,
          ),
        ],
        itemsByTransaction: const <int, List<ReceiptLineItem>>{
          5: <ReceiptLineItem>[
            ReceiptLineItem(
              productId: '1',
              name: 'Gula, 1kg',
              price: 16000,
              qty: 2,
            ),
          ],
        },
        customerByTransaction: const <int, String>{},
        debtPayments: <DebtPaymentRecord>[
          DebtPaymentRecord(
            id: 1,
            debtId: 2,
            amount: 20000,
            note: 'Transfer',
            createdAt: t2,
            customerName: 'Bu Sari',
          ),
        ],
      );

      expect(csv.startsWith('\uFEFF'), isTrue);
      expect(csv, contains('Tanggal,Jam,Jenis,No Struk,Metode,Pelanggan'));
      expect(csv, contains('#000005,Tunai,,"Gula, 1kg x2",32000,50000,18000'));
      expect(csv, contains('Pelunasan Piutang,,Pelunasan,Bu Sari,Transfer,20000'));
    });

    test('builds inventory CSV with categories and stock health statuses', () {
      final String csv = PosCsvExporter.buildInventoryCsv(
        products: const <Product>[
          Product(
            id: 1,
            name: 'Beras 5kg',
            categoryId: 10,
            price: 75000,
            wholesalePrice: 72000,
            stock: 20,
            lowStockThreshold: 5,
            barcode: '899111',
            trackStock: true,
          ),
          Product(
            id: 2,
            name: 'Minyak 1L',
            categoryId: 10,
            price: 18000,
            wholesalePrice: 17000,
            stock: 2,
            lowStockThreshold: 5,
            trackStock: true,
          ),
          Product(
            id: 3,
            name: 'Telur',
            price: 28000,
            wholesalePrice: 27000,
            stock: 0,
            lowStockThreshold: 3,
            trackStock: true,
          ),
          Product(
            id: 4,
            name: 'Es Batu',
            price: 2000,
            wholesalePrice: 2000,
            stock: 0,
            lowStockThreshold: 0,
            trackStock: false,
          ),
        ],
        categoryNames: const <int, String>{10: 'Sembako'},
      );

      expect(csv.startsWith('\uFEFF'), isTrue);
      expect(csv, contains('1,Beras 5kg,Sembako,899111,75000,72000,Ya,20,5,Aman'));
      expect(csv, contains('2,Minyak 1L,Sembako,,18000,17000,Ya,2,5,Stok Menipis'));
      expect(csv, contains('3,Telur,,,28000,27000,Ya,0,3,Habis'));
      expect(csv, contains('4,Es Batu,,,2000,2000,Tidak,0,0,Tanpa Stok'));
    });
  });

  group('Batch queries & UI CSV export triggers', () {
    testWidgets(
      'HistoryPage CSV button exports sales + debt customer via zero-N+1 batch queries',
      (WidgetTester tester) async {
        final AppDatabase db = AppDatabase.inMemory();
        addTearDown(db.close);
        final CashierRepositoryImpl cashierRepo = CashierRepositoryImpl(db);
        final DebtRepositoryImpl debtRepo = DebtRepositoryImpl(db);
        final SettingsRepositoryImpl settingsRepo = SettingsRepositoryImpl(db);

        final Customer customer = (await debtRepo.addCustomer(
          name: 'Pak Andi',
        ))
            .dataOrNull!;
        await cashierRepo.createDebtCheckout(
          total: 40000,
          downPayment: 10000,
          customer: customer,
          items: const <CartItem>[
            CartItem(
              cartItemId: 'custom_1',
              productId: 'custom_1',
              name: 'Kopi Tubruk',
              price: 20000,
              qty: 2,
              isCustom: true,
            ),
          ],
        );

        final HistoryBloc historyBloc = HistoryBloc(
          cashierRepository: cashierRepo,
          debtRepository: debtRepo,
        )..add(const HistoryLoaded());
        addTearDown(historyBloc.close);

        String? exportedCsv;
        String? exportedFileName;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: BlocProvider<HistoryBloc>.value(
              value: historyBloc,
              child: HistoryPage(
                cashierRepository: cashierRepo,
                debtRepository: debtRepo,
                settingsRepository: settingsRepo,
                onShareCsv: ({
                  required String csvContent,
                  required String fileName,
                  required String subject,
                  Rect? sharePositionOrigin,
                }) async {
                  exportedCsv = csvContent;
                  exportedFileName = fileName;
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.file_download_outlined));
        await tester.pumpAndSettle();

        expect(exportedFileName, startsWith('laporan-penjualan-'));
        expect(exportedFileName, endsWith('.csv'));
        expect(exportedCsv, contains('Pak Andi'));
        expect(exportedCsv, contains('Kopi Tubruk x2'));
      },
    );

    testWidgets(
      'ProductsPage CSV button exports current inventory list',
      (WidgetTester tester) async {
        final _MockProductsBloc productsBloc = _MockProductsBloc();
        final _MockCategoriesBloc categoriesBloc = _MockCategoriesBloc();

        const List<Product> items = <Product>[
          Product(
            id: 1,
            name: 'Garam Dapur',
            categoryId: 2,
            price: 5000,
            wholesalePrice: 4500,
            stock: 8,
            lowStockThreshold: 3,
            trackStock: true,
          ),
        ];

        whenListen(
          productsBloc,
          const Stream<ProductsState>.empty(),
          initialState: const ProductsState(
            products: items,
            isLoading: false,
          ),
        );
        when(productsBloc.fetchProductsForExport).thenAnswer((_) async => items);
        whenListen(
          categoriesBloc,
          const Stream<CategoriesState>.empty(),
          initialState: const CategoriesState(
            categories: <Category>[Category(id: 2, name: 'bumbu dapur')],
            isLoading: false,
          ),
        );

        String? exportedCsv;
        String? exportedFileName;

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
              child: ProductsPage(
                onShareCsv: ({
                  required String csvContent,
                  required String fileName,
                  required String subject,
                  Rect? sharePositionOrigin,
                }) async {
                  exportedCsv = csvContent;
                  exportedFileName = fileName;
                },
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.byIcon(Icons.file_download_outlined));
        await tester.pumpAndSettle();

        expect(exportedFileName, startsWith('stok-produk-'));
        expect(exportedCsv, contains('Garam Dapur,Bumbu dapur'));
      },
    );
  });
}
