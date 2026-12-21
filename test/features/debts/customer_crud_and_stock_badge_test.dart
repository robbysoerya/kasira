import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pos_app_mobile/app/shell/navigation_badge_cubit.dart';
import 'package:pos_app_mobile/core/database/app_database.dart';
import 'package:pos_app_mobile/core/error/failures.dart';
import 'package:pos_app_mobile/core/theme/app_theme.dart';
import 'package:pos_app_mobile/features/cashier/data/repositories/cashier_repository_impl.dart';
import 'package:pos_app_mobile/features/cashier/domain/entities/cart_item.dart';
import 'package:pos_app_mobile/features/cashier/domain/repositories/cashier_repository.dart';
import 'package:pos_app_mobile/features/debts/data/repositories/debt_repository_impl.dart';
import 'package:pos_app_mobile/features/debts/domain/entities/customer.dart';
import 'package:pos_app_mobile/features/debts/presentation/bloc/debts_bloc.dart';
import 'package:pos_app_mobile/features/debts/presentation/pages/debts_page.dart';
import 'package:pos_app_mobile/features/printer/presentation/bloc/printer_bloc.dart';
import 'package:pos_app_mobile/features/products/data/repositories/product_repository_impl.dart';
import 'package:pos_app_mobile/features/products/domain/entities/product.dart';
import 'package:pos_app_mobile/features/products/domain/entities/stock_movement.dart';
import 'package:pos_app_mobile/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:pos_app_mobile/features/settings/domain/entities/app_settings.dart';
import 'package:pos_app_mobile/features/settings/domain/repositories/settings_repository.dart';
import 'package:pos_app_mobile/l10n/generated/app_localizations.dart';

class _MockDebtsBloc extends MockBloc<DebtsEvent, DebtsState>
    implements DebtsBloc {}

class _MockPrinterBloc extends MockBloc<PrinterEvent, PrinterState>
    implements PrinterBloc {}

class _MockCashierRepository extends Mock implements CashierRepository {}

class _MockSettingsRepository extends Mock implements SettingsRepository {}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
    registerFallbackValue(const DebtsStarted());
  });

  group('Low-stock NavigationBadgeCubit & Customer CRUD (SQLite)', () {
    late AppDatabase db;
    late ProductRepositoryImpl productRepo;
    late DebtRepositoryImpl debtRepo;
    late CashierRepositoryImpl cashierRepo;
    late SettingsRepositoryImpl settingsRepo;

    setUp(() {
      db = AppDatabase.inMemory();
      productRepo = ProductRepositoryImpl(db);
      debtRepo = DebtRepositoryImpl(db);
      cashierRepo = CashierRepositoryImpl(db);
      settingsRepo = SettingsRepositoryImpl(db);
    });

    tearDown(() async {
      await db.close();
    });

    test(
      'NavigationBadgeCubit streams live lowStockCount as tracked products change',
      () async {
        final NavigationBadgeCubit cubit = NavigationBadgeCubit(
          debtRepository: debtRepo,
          productRepository: productRepo,
          settingsRepository: settingsRepo,
        );
        addTearDown(cubit.close);

        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(cubit.state.lowStockCount, 0);

        // Untracked product should NOT increment lowStockCount
        await productRepo.addProduct(
          const ProductInput(
            name: 'Es Batu',
            price: 2000,
            wholesalePrice: 2000,
            stock: 0,
            lowStockThreshold: 0,
            trackStock: false,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(cubit.state.lowStockCount, 0);

        // Low-stock tracked product increments lowStockCount to 1
        final Product lowProduct = (await productRepo.addProduct(
          const ProductInput(
            name: 'Gula 1kg',
            price: 16000,
            wholesalePrice: 15000,
            stock: 2,
            lowStockThreshold: 5,
            trackStock: true,
          ),
        ))
            .dataOrNull!;
        await Future<void>.delayed(const Duration(milliseconds: 40));
        expect(cubit.state.lowStockCount, 1);

        // Restocking above threshold drops lowStockCount back to 0
        await productRepo.submitStockAdjustment(
          productId: lowProduct.id,
          mode: StockAdjustmentMode.restock,
          quantity: 10,
        );
        await Future<void>.delayed(const Duration(milliseconds: 40));
        expect(cubit.state.lowStockCount, 0);
      },
    );

    test(
      'updateCustomer checks case-insensitive uniqueness and deleteCustomer blocks when debts exist',
      () async {
        final Customer c1 = (await debtRepo.addCustomer(
          name: 'Bu Sari',
          phone: '0811111',
        ))
            .dataOrNull!;
        final Customer c2 = (await debtRepo.addCustomer(
          name: 'Pak Budi',
          phone: '0822222',
        ))
            .dataOrNull!;

        // Updating own phone with same name succeeds
        final selfUpdate = await debtRepo.updateCustomer(
          id: c1.id,
          name: 'Bu Sari',
          phone: '0899999',
        );
        expect(selfUpdate.isSuccess, isTrue);
        expect(selfUpdate.dataOrNull!.phone, '0899999');

        // Renaming to collide with Pak Budi fails with DuplicateNameFailure
        final dupUpdate = await debtRepo.updateCustomer(
          id: c1.id,
          name: 'pak budi',
          phone: '0899999',
        );
        expect(dupUpdate.failureOrNull, isA<DuplicateNameFailure>());

        // Record a debt on c1 -> deleteCustomer must block with CustomerHasDebtsFailure
        await cashierRepo.createDebtCheckout(
          total: 25000,
          downPayment: 0,
          customer: c1,
          items: const <CartItem>[
            CartItem(
              cartItemId: 'custom_1',
              productId: 'custom_1',
              name: 'Order',
              price: 25000,
              qty: 1,
              isCustom: true,
            ),
          ],
        );
        final blockedDel = await debtRepo.deleteCustomer(c1.id);
        expect(blockedDel.failureOrNull, isA<CustomerHasDebtsFailure>());

        // Deleting c2 (zero debts) succeeds
        final cleanDel = await debtRepo.deleteCustomer(c2.id);
        expect(cleanDel.isSuccess, isTrue);
        final List<Customer> remaining = await debtRepo.watchCustomers().first;
        expect(remaining.map((Customer c) => c.id).toList(), <int>[c1.id]);
      },
    );
  });

  group('DebtsPage customer edit, delete & payment receipt UI', () {
    testWidgets(
      'edit & delete menu actions dispatch DebtsBloc events and payment row opens receipt sheet',
      (WidgetTester tester) async {
        final _MockDebtsBloc debtsBloc = _MockDebtsBloc();
        final _MockPrinterBloc printerBloc = _MockPrinterBloc();
        final _MockCashierRepository cashierRepo = _MockCashierRepository();
        final _MockSettingsRepository settingsRepo = _MockSettingsRepository();

        when(settingsRepo.getSettings).thenAnswer(
          (_) async => const AppSettingsData(storeName: 'Toko Jaya'),
        );

        const Customer customer = Customer(
          id: 5,
          name: 'Bu Sari',
          phone: '08123456',
        );
        final Debt debt = Debt(
          id: 1,
          customerId: 5,
          transactionId: 33,
          amount: 50000,
          paidAmount: 20000,
          status: DebtStatus.partial,
          createdAt: DateTime(2026, 12, 17, 10, 0),
          payments: <DebtPaymentRecord>[
            DebtPaymentRecord(
              id: 9,
              debtId: 1,
              amount: 20000,
              note: 'DP awal',
              createdAt: DateTime(2026, 12, 17, 10, 0),
            ),
          ],
        );

        whenListen(
          debtsBloc,
          const Stream<DebtsState>.empty(),
          initialState: DebtsState(
            isLoading: false,
            selectedCustomer: customer,
            selectedCustomerDebts: <Debt>[debt],
          ),
        );
        whenListen(
          printerBloc,
          const Stream<PrinterState>.empty(),
          initialState: const PrinterState(),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MultiBlocProvider(
              providers: <BlocProvider<dynamic>>[
                BlocProvider<DebtsBloc>.value(value: debtsBloc),
                BlocProvider<PrinterBloc>.value(value: printerBloc),
              ],
              child: DebtsPage(
                cashierRepository: cashierRepo,
                settingsRepository: settingsRepo,
              ),
            ),
          ),
        );
        await tester.pump();

        // 1. Edit customer via popup menu
        await tester.tap(find.byIcon(Icons.more_vert_rounded));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit'));
        await tester.pumpAndSettle();

        expect(find.text('Edit Pelanggan'), findsOneWidget);
        await tester.enterText(find.byType(TextField).first, 'Bu Sari Baru');
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle();

        verify(
          () => debtsBloc.add(
            const DebtCustomerUpdated(
              id: 5,
              name: 'Bu Sari Baru',
              phone: '08123456',
            ),
          ),
        ).called(1);

        // 2. Delete customer via popup menu + confirm dialog
        await tester.tap(find.byIcon(Icons.more_vert_rounded));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hapus'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ya, Hapus'));
        await tester.pumpAndSettle();

        verify(
          () => debtsBloc.add(const DebtCustomerDeleted(5)),
        ).called(1);

        // 3. Tap payment row to open DebtPaymentDetailSheet with Share & Print
        await tester.ensureVisible(find.byIcon(Icons.receipt_long_outlined));
        await tester.tap(find.byIcon(Icons.receipt_long_outlined));
        await tester.pumpAndSettle();

        expect(find.text('Detail Pelunasan'), findsOneWidget);
        expect(find.text('Bagikan'), findsOneWidget);
        expect(find.text('Cetak'), findsOneWidget);
      },
    );
  });
}
