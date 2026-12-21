import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pos_app_mobile/core/config/app_flavor.dart';
import 'package:pos_app_mobile/core/responsive/app_screen.dart';
import 'package:pos_app_mobile/core/theme/app_theme.dart';
import 'package:pos_app_mobile/core/widgets/barcode_scanner_sheet.dart';
import 'package:pos_app_mobile/features/auth/domain/entities/auth_account.dart';
import 'package:pos_app_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:pos_app_mobile/features/auth/presentation/pages/auth_page.dart';
import 'package:pos_app_mobile/features/backup/domain/entities/cloud_backup_item.dart';
import 'package:pos_app_mobile/features/backup/presentation/bloc/backup_bloc.dart';
import 'package:pos_app_mobile/features/backup/presentation/widgets/backup_progress_dialog.dart';
import 'package:pos_app_mobile/features/cashier/domain/entities/cart_item.dart';
import 'package:pos_app_mobile/features/cashier/domain/repositories/cashier_repository.dart';
import 'package:pos_app_mobile/features/cashier/presentation/bloc/cart_bloc.dart';
import 'package:pos_app_mobile/features/cashier/presentation/bloc/catalog_bloc.dart';
import 'package:pos_app_mobile/features/cashier/presentation/bloc/checkout_bloc.dart';
import 'package:pos_app_mobile/features/cashier/presentation/pages/cashier_page.dart';
import 'package:pos_app_mobile/features/cashier/presentation/widgets/cart_payment_panel.dart';
import 'package:pos_app_mobile/features/cashier/presentation/widgets/cashier_dialogs.dart';
import 'package:pos_app_mobile/features/cashier/presentation/widgets/receipt_dialog.dart';
import 'package:pos_app_mobile/features/categories/domain/entities/category.dart';
import 'package:pos_app_mobile/features/categories/presentation/bloc/categories_bloc.dart';
import 'package:pos_app_mobile/features/categories/presentation/pages/categories_page.dart';
import 'package:pos_app_mobile/features/categories/presentation/widgets/category_picker_sheet.dart';
import 'package:pos_app_mobile/features/debts/domain/entities/customer.dart';
import 'package:pos_app_mobile/features/debts/domain/repositories/debt_repository.dart';
import 'package:pos_app_mobile/features/debts/presentation/bloc/debts_bloc.dart';
import 'package:pos_app_mobile/features/debts/presentation/pages/debts_page.dart';
import 'package:pos_app_mobile/features/debts/presentation/widgets/debt_dialogs.dart';
import 'package:pos_app_mobile/features/history/presentation/bloc/history_bloc.dart';
import 'package:pos_app_mobile/features/history/presentation/pages/history_page.dart';
import 'package:pos_app_mobile/features/history/presentation/widgets/history_ledger_widgets.dart';
import 'package:pos_app_mobile/features/lan_sync/domain/entities/lan_sync_models.dart';
import 'package:pos_app_mobile/features/lan_sync/domain/repositories/lan_sync_repository.dart';
import 'package:pos_app_mobile/features/lan_sync/presentation/bloc/lan_sync_bloc.dart';
import 'package:pos_app_mobile/features/lan_sync/presentation/widgets/lan_sync_settings_sheet.dart';
import 'package:pos_app_mobile/features/lan_sync/presentation/widgets/lan_sync_status_widgets.dart';
import 'package:pos_app_mobile/features/printer/domain/entities/printer_device.dart';
import 'package:pos_app_mobile/features/printer/presentation/bloc/printer_bloc.dart';
import 'package:pos_app_mobile/features/printer/presentation/widgets/printer_discovery_sheet.dart';
import 'package:pos_app_mobile/features/products/domain/entities/product.dart';
import 'package:pos_app_mobile/features/products/presentation/bloc/products_bloc.dart';
import 'package:pos_app_mobile/features/products/presentation/pages/products_page.dart';
import 'package:pos_app_mobile/features/products/presentation/widgets/product_form_dialog.dart';
import 'package:pos_app_mobile/features/products/presentation/widgets/stock_sheets.dart';
import 'package:pos_app_mobile/features/settings/domain/entities/app_settings.dart';
import 'package:pos_app_mobile/features/settings/domain/repositories/settings_repository.dart';
import 'package:pos_app_mobile/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:pos_app_mobile/features/settings/presentation/pages/settings_page.dart';
import 'package:pos_app_mobile/l10n/generated/app_localizations.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockCatalogBloc extends MockBloc<CatalogEvent, CatalogState>
    implements CatalogBloc {}

class _MockCartBloc extends MockBloc<CartEvent, CartState>
    implements CartBloc {}

class _MockCheckoutBloc extends MockBloc<CheckoutEvent, CheckoutState>
    implements CheckoutBloc {}

class _MockCategoriesBloc extends MockBloc<CategoriesEvent, CategoriesState>
    implements CategoriesBloc {}

class _MockProductsBloc extends MockBloc<ProductsEvent, ProductsState>
    implements ProductsBloc {}

class _MockHistoryBloc extends MockBloc<HistoryEvent, HistoryState>
    implements HistoryBloc {}

class _MockDebtsBloc extends MockBloc<DebtsEvent, DebtsState>
    implements DebtsBloc {}

class _MockSettingsBloc extends MockBloc<SettingsEvent, SettingsState>
    implements SettingsBloc {}

class _MockBackupBloc extends MockBloc<BackupEvent, BackupState>
    implements BackupBloc {}

class _MockPrinterBloc extends MockBloc<PrinterEvent, PrinterState>
    implements PrinterBloc {}

class _MockLanSyncBloc extends MockBloc<LanSyncEvent, LanSyncState>
    implements LanSyncBloc {}

class _MockDebtRepository extends Mock implements DebtRepository {}

class _MockSettingsRepository extends Mock implements SettingsRepository {}

class _MockCashierRepository extends Mock implements CashierRepository {}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  final DateTime now = DateTime(2026, 12, 16, 14, 30);

  const List<Category> sampleCategories = <Category>[
    Category(id: 1, name: 'minuman kemasan dingin'),
    Category(id: 2, name: 'makanan ringan & sembako'),
  ];

  const List<Product> sampleProducts = <Product>[
    Product(
      id: 1,
      name: 'Beras Premium Pandan Wangi Kemasan 50kg Super',
      categoryId: 2,
      price: 1250000,
      wholesalePrice: 1180000,
      stock: 125,
      lowStockThreshold: 10,
      trackStock: true,
      barcode: '8991234567890',
    ),
    Product(
      id: 2,
      name: 'Minyak Goreng Kemasan 2L Refill',
      categoryId: 2,
      price: 38500,
      wholesalePrice: 36000,
      stock: 3,
      lowStockThreshold: 5,
      trackStock: true,
    ),
  ];

  final List<CartItem> sampleCartItems = <CartItem>[
    const CartItem(
      cartItemId: 'c1',
      productId: '1',
      name: 'Beras Premium Pandan Wangi Kemasan 50kg Super',
      price: 1250000,
      qty: 12,
      maxStock: 125,
    ),
  ];

  final List<HeldCart> sampleHeldCarts = <HeldCart>[
    HeldCart(
      id: 'h1',
      note: 'Pelanggan Grosir Toko Makmur Sentosa',
      isWholesale: true,
      items: sampleCartItems,
      createdAt: now,
    ),
  ];

  const Customer sampleCustomer = Customer(
    id: 1,
    name: 'Toko Sembako Sumber Rejeki Jaya Abadi',
    phone: '08123456789012',
  );

  final Debt sampleDebt = Debt(
    id: 1,
    customerId: 1,
    transactionId: 1024,
    amount: 15000000,
    paidAmount: 2500000,
    status: DebtStatus.partial,
    createdAt: now.subtract(const Duration(days: 12)),
    payments: <DebtPaymentRecord>[
      DebtPaymentRecord(
        id: 1,
        debtId: 1,
        amount: 2500000,
        note: 'Transfer BCA termin pertama',
        createdAt: now.subtract(const Duration(days: 5)),
        customerName: sampleCustomer.name,
      ),
    ],
  );

  final ReceiptData sampleDebtReceipt = ReceiptData(
    transactionId: 1024,
    createdAt: now,
    total: 15000000,
    payment: 2500000,
    change: 0,
    paymentType: PaymentMethodType.debt,
    customerName: sampleCustomer.name,
    items: const <ReceiptLineItem>[
      ReceiptLineItem(
        productId: '1',
        name: 'Beras Premium Pandan Wangi Kemasan 50kg Super',
        price: 1250000,
        qty: 12,
      ),
    ],
  );

  const StoreProfile sampleStoreProfile = StoreProfile(
    name: 'Toko Serba Ada Makmur',
    address: 'Jl. Merdeka No. 123',
    phone: '08123456789',
    receiptFooter: 'Terima kasih telah berbelanja!',
  );

  Future<void> pumpAtViewport(
    WidgetTester tester, {
    required Size size,
    required Widget child,
    double textScale = 1.0,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (_, Widget? body) => AppScreenScope(
            child: body ?? const SizedBox.shrink(),
          ),
          home: child,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  late _MockAuthBloc authBloc;
  late _MockCatalogBloc catalogBloc;
  late _MockCartBloc cartBloc;
  late _MockCheckoutBloc checkoutBloc;
  late _MockCategoriesBloc categoriesBloc;
  late _MockProductsBloc productsBloc;
  late _MockHistoryBloc historyBloc;
  late _MockDebtsBloc debtsBloc;
  late _MockSettingsBloc settingsBloc;
  late _MockBackupBloc backupBloc;
  late _MockPrinterBloc printerBloc;
  late _MockDebtRepository debtRepository;
  late _MockSettingsRepository settingsRepository;
  late _MockCashierRepository cashierRepository;

  setUp(() {
    authBloc = _MockAuthBloc();
    catalogBloc = _MockCatalogBloc();
    cartBloc = _MockCartBloc();
    checkoutBloc = _MockCheckoutBloc();
    categoriesBloc = _MockCategoriesBloc();
    productsBloc = _MockProductsBloc();
    historyBloc = _MockHistoryBloc();
    debtsBloc = _MockDebtsBloc();
    settingsBloc = _MockSettingsBloc();
    backupBloc = _MockBackupBloc();
    printerBloc = _MockPrinterBloc();
    debtRepository = _MockDebtRepository();
    settingsRepository = _MockSettingsRepository();
    cashierRepository = _MockCashierRepository();

    when(() => settingsRepository.getSettings())
        .thenAnswer((_) async => const AppSettingsData());

    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: const AuthState(
        status: AuthStatus.authenticated,
        account: AuthAccount(
          provider: AuthProviderType.google,
          accountId: 'g-1',
          email: 'pemilik.toko.sumber.rejeki@gmail.com',
          displayName: 'Budi Santoso Wijaya',
        ),
      ),
    );
    whenListen(
      catalogBloc,
      const Stream<CatalogState>.empty(),
      initialState: const CatalogState(
        products: sampleProducts,
        isLoading: false,
      ),
    );
    whenListen(
      cartBloc,
      const Stream<CartState>.empty(),
      initialState: CartState(
        items: sampleCartItems,
        heldCarts: sampleHeldCarts,
      ),
    );
    whenListen(
      checkoutBloc,
      const Stream<CheckoutState>.empty(),
      initialState: const CheckoutState(paymentInput: '16000000'),
    );
    whenListen(
      categoriesBloc,
      const Stream<CategoriesState>.empty(),
      initialState: const CategoriesState(
        categories: sampleCategories,
        isLoading: false,
      ),
    );
    whenListen(
      productsBloc,
      const Stream<ProductsState>.empty(),
      initialState: const ProductsState(
        products: sampleProducts,
        lowStockCount: 12,
        outOfStockCount: 5,
        isLoading: false,
      ),
    );
    whenListen(
      historyBloc,
      const Stream<HistoryState>.empty(),
      initialState: HistoryState(
        startDate: now.subtract(const Duration(days: 7)),
        endDate: now,
        isLoading: false,
        transactionCount: 142,
        totalRevenue: 45850000,
        cashRevenue: 24500000,
        cashCount: 98,
        qrisRevenue: 16850000,
        qrisCount: 34,
        debtPaymentsCollected: 4500000,
        debtSalesTotal: 17000000,
        debtCount: 10,
        remainingDebt: 12500000,
        bestSeller: 'Beras Premium Pandan Wangi 50kg',
        largestTransaction: 15000000,
        allEntries: <HistoryFeedEntry>[
          HistoryTransactionEntry(
            TransactionRecord(
              id: 1024,
              createdAt: now,
              total: 15000000,
              payment: 2500000,
              change: 0,
              itemCount: 12,
              paymentType: PaymentMethodType.debt,
            ),
          ),
          HistoryDebtPaymentEntry(sampleDebt.payments.first),
        ],
      ),
    );
    whenListen(
      debtsBloc,
      const Stream<DebtsState>.empty(),
      initialState: DebtsState(
        isLoading: false,
        customers: const <CustomerWithDebtSummary>[
          CustomerWithDebtSummary(
            customer: sampleCustomer,
            outstandingAmount: 12500000,
            severity: DebtAgeSeverity.danger,
          ),
        ],
        selectedCustomer: sampleCustomer,
        selectedCustomerDebts: <Debt>[sampleDebt],
      ),
    );
    whenListen(
      settingsBloc,
      const Stream<SettingsState>.empty(),
      initialState: SettingsState(
        isLoaded: true,
        needsBackup: true,
        data: AppSettingsData(
          storeName: 'Toko Serba Ada Makmur',
          lastBackupTime: now.subtract(const Duration(days: 10)),
        ),
      ),
    );
    whenListen(
      backupBloc,
      const Stream<BackupState>.empty(),
      initialState: BackupState(
        cloudBackups: <CloudBackupItem>[
          CloudBackupItem(
            id: 'b1',
            fileName: 'pos_backup_toko_serba_ada_makmur_2026-12-16.json.gz',
            createdAt: now,
          ),
        ],
      ),
    );
    whenListen(
      printerBloc,
      const Stream<PrinterState>.empty(),
      initialState: const PrinterState(
        isConnected: true,
        savedDevice: PrinterDevice(
          id: 'AA:BB:CC:DD:EE:FF',
          name: 'Thermal Printer RPP02N Bluetooth 58mm',
        ),
        discoveredDevices: <PrinterDevice>[
          PrinterDevice(
            id: 'AA:BB:CC:DD:EE:FF',
            name: 'Thermal Printer RPP02N Bluetooth 58mm',
          ),
        ],
      ),
    );
  });

  final List<(String, Size, double)> viewports = <(String, Size, double)>[
    ('small phone 320x568 @ 1.0x', const Size(320, 568), 1.0),
    ('small phone 320x568 @ 1.3x', const Size(320, 568), 1.3),
    ('phone 360x640 @ 1.3x', const Size(360, 640), 1.3),
    ('medium tablet 720x1024 @ 1.2x', const Size(720, 1024), 1.2),
    ('short tablet 840x520 @ 1.2x', const Size(840, 520), 1.2),
    ('tablet 1024x768 @ 1.0x', const Size(1024, 768), 1.0),
  ];

  for (final (String label, Size size, double scale) in viewports) {
    group('No layout overflow on $label', () {
      testWidgets('AuthPage', (WidgetTester tester) async {
        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: BlocProvider<AuthBloc>.value(
            value: authBloc,
            child: const AuthPage(
              flavorConfig: AppFlavorConfig(provider: CloudProvider.google),
            ),
          ),
        );
      });

      testWidgets('CashierPage', (WidgetTester tester) async {
        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<CatalogBloc>.value(value: catalogBloc),
              BlocProvider<CartBloc>.value(value: cartBloc),
              BlocProvider<CheckoutBloc>.value(value: checkoutBloc),
              BlocProvider<CategoriesBloc>.value(value: categoriesBloc),
              BlocProvider<PrinterBloc>.value(value: printerBloc),
            ],
            child: CashierPage(
              debtRepository: debtRepository,
              settingsRepository: settingsRepository,
            ),
          ),
        );
      });

      testWidgets('CartPaymentPanel (review, payment tender & empty)', (
        WidgetTester tester,
      ) async {
        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: Scaffold(
            body: MultiBlocProvider(
              providers: <BlocProvider<dynamic>>[
                BlocProvider<CartBloc>.value(value: cartBloc),
                BlocProvider<CheckoutBloc>.value(value: checkoutBloc),
                BlocProvider<PrinterBloc>.value(value: printerBloc),
              ],
              child: CartPaymentPanel(
                debtRepository: debtRepository,
                settingsRepository: settingsRepository,
                isBottomSheet: true,
              ),
            ),
          ),
        );

        // Step 2: Payment Tender (Cash -> QRIS -> Debt)
        await tester.tap(find.text('Lanjutkan Pembayaran'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('QRIS'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Hutang'));
        await tester.pumpAndSettle();

        final _MockCartBloc emptyCartBloc = _MockCartBloc();
        whenListen(
          emptyCartBloc,
          const Stream<CartState>.empty(),
          initialState: const CartState(),
        );
        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: Scaffold(
            body: MultiBlocProvider(
              providers: <BlocProvider<dynamic>>[
                BlocProvider<CartBloc>.value(value: emptyCartBloc),
                BlocProvider<CheckoutBloc>.value(value: checkoutBloc),
                BlocProvider<PrinterBloc>.value(value: printerBloc),
              ],
              child: CartPaymentPanel(
                debtRepository: debtRepository,
                settingsRepository: settingsRepository,
                isBottomSheet: true,
              ),
            ),
          ),
        );
      });

      testWidgets('ProductsPage', (WidgetTester tester) async {
        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<ProductsBloc>.value(value: productsBloc),
              BlocProvider<CategoriesBloc>.value(value: categoriesBloc),
            ],
            child: const ProductsPage(),
          ),
        );
      });

      testWidgets('CategoriesPage', (WidgetTester tester) async {
        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: BlocProvider<CategoriesBloc>.value(
            value: categoriesBloc,
            child: const CategoriesPage(),
          ),
        );
      });

      testWidgets('HistoryPage & Ringkasan Kasir sheet',
          (WidgetTester tester) async {
        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<HistoryBloc>.value(value: historyBloc),
              BlocProvider<PrinterBloc>.value(value: printerBloc),
            ],
            child: HistoryPage(
              cashierRepository: cashierRepository,
              debtRepository: debtRepository,
              settingsRepository: settingsRepository,
            ),
          ),
        );

        final Finder closingTrigger = find.text('Ringkasan Kasir');
        await tester.ensureVisible(closingTrigger);
        await tester.pumpAndSettle();
        await tester.tap(closingTrigger);
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), '28500000');
        await tester.pumpAndSettle();
      });

      testWidgets('DebtsPage (list & detail views)', (WidgetTester tester) async {
        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<DebtsBloc>.value(value: debtsBloc),
              BlocProvider<PrinterBloc>.value(value: printerBloc),
            ],
            child: DebtsPage(
              cashierRepository: cashierRepository,
              settingsRepository: settingsRepository,
            ),
          ),
        );

        final _MockDebtsBloc listDebtsBloc = _MockDebtsBloc();
        whenListen(
          listDebtsBloc,
          const Stream<DebtsState>.empty(),
          initialState: const DebtsState(
            isLoading: false,
            customers: <CustomerWithDebtSummary>[
              CustomerWithDebtSummary(
                customer: sampleCustomer,
                outstandingAmount: 12500000,
                severity: DebtAgeSeverity.danger,
              ),
            ],
          ),
        );
        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<DebtsBloc>.value(value: listDebtsBloc),
              BlocProvider<PrinterBloc>.value(value: printerBloc),
            ],
            child: DebtsPage(
              cashierRepository: cashierRepository,
              settingsRepository: settingsRepository,
            ),
          ),
        );
      });

      testWidgets('SettingsPage & drill-down sheets', (
        WidgetTester tester,
      ) async {
        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<AuthBloc>.value(value: authBloc),
              BlocProvider<SettingsBloc>.value(value: settingsBloc),
              BlocProvider<BackupBloc>.value(value: backupBloc),
              BlocProvider<PrinterBloc>.value(value: printerBloc),
            ],
            child: const SettingsPage(),
          ),
        );

        for (final String rowLabel in <String>[
          'Informasi Toko',
          'Printer Bluetooth',
          'Backup & Restore',
        ]) {
          final Finder rowFinder = find.text(rowLabel);
          await tester.ensureVisible(rowFinder);
          await tester.tap(rowFinder);
          await tester.pumpAndSettle();
          await tester.tap(find.byIcon(Icons.close_rounded).last);
          await tester.pumpAndSettle();
        }
      });

      testWidgets('Dialogs & Sheets', (WidgetTester tester) async {
        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<PrinterBloc>.value(value: printerBloc),
            ],
            child: ReceiptDialog(
              receipt: sampleDebtReceipt,
              storeProfile: sampleStoreProfile,
              title: 'Transaksi Berhasil',
            ),
          ),
        );

        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<PrinterBloc>.value(value: printerBloc),
            ],
            child: ReceiptDialog(
              receipt: ReceiptData(
                transactionId: 1025,
                createdAt: now,
                total: 15000000,
                payment: 20000000,
                change: 5000000,
                paymentType: PaymentMethodType.cash,
                items: sampleDebtReceipt.items,
              ),
              storeProfile: sampleStoreProfile,
              title: 'Detail #001025',
              isReprint: true,
              onVoidTransaction: () async => true,
            ),
          ),
        );

        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: HeldCartsDialog(
            heldCarts: sampleHeldCarts,
            onDelete: (_) {},
            onResume: (_) {},
          ),
        );

        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: ProductFormDialog(
            categories: sampleCategories,
            title: 'Tambah Produk',
            initialProduct: sampleProducts.first,
          ),
        );

        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: Scaffold(
            body: ProductFormDialog(
              categories: sampleCategories,
              title: 'Tambah Produk',
              initialProduct: sampleProducts.first,
              isBottomSheet: true,
            ),
          ),
        );

        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: const CustomProductDialog(),
        );

        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: const QrisPaymentDialog(total: 15000000),
        );

        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: CustomerPickerDialog(
            customers: const <Customer>[sampleCustomer],
            onCreateCustomer: (_, _) async => sampleCustomer,
          ),
        );

        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: const DuplicateBarcodePickerDialog(
            barcode: '8991234567890',
            products: sampleProducts,
            isWholesale: false,
          ),
        );

        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: const HoldCartNoteDialog(),
        );

        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: Scaffold(
            body: BlocProvider<PrinterBloc>.value(
              value: printerBloc,
              child: const PrinterDiscoverySheet(),
            ),
          ),
        );

        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: const Scaffold(
            body: CategoryPickerSheet(
              categories: sampleCategories,
              selectedCategoryId: 1,
            ),
          ),
        );

        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: Scaffold(
            body: StockAdjustSheet(
              product: sampleProducts.first,
            ),
          ),
        );

        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: Scaffold(
            body: StockMovementHistorySheet(
              product: sampleProducts.first,
              onRequestAdjust: () {},
              loadMovements: () async => <StockMovementRecord>[
                StockMovementRecord(
                  id: 3,
                  productId: 1,
                  delta: 2,
                  rawReason: 'void: #001025',
                  kind: StockMovementKind.voidRestore,
                  note: '#001025',
                  createdAt: now,
                  transactionId: 1025,
                ),
                StockMovementRecord(
                  id: 2,
                  productId: 1,
                  delta: -5,
                  rawReason: 'sale',
                  kind: StockMovementKind.sale,
                  note: '',
                  createdAt: now.subtract(const Duration(minutes: 15)),
                  transactionId: 1024,
                ),
                StockMovementRecord(
                  id: 1,
                  productId: 1,
                  delta: 50,
                  rawReason: 'restock: Kulakan distributor utama',
                  kind: StockMovementKind.restock,
                  note: 'Kulakan distributor utama',
                  createdAt: now.subtract(const Duration(hours: 2)),
                ),
              ],
            ),
          ),
        );

        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: Scaffold(
            body: BarcodeScannerSheet(
              showManualFallback: true,
              cameraBuilder: (_) => const ColoredBox(color: Colors.black),
            ),
          ),
        );

        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: BlocProvider<PrinterBloc>.value(
            value: printerBloc,
            child: Scaffold(
              body: DebtPaymentDetailSheet(
                payment: DebtPaymentRecord(
                  id: 1,
                  debtId: 1,
                  amount: 1250000,
                  note: 'Transfer rekening bank utama',
                  createdAt: now,
                  customerName: sampleCustomer.name,
                ),
                storeProfile: sampleStoreProfile,
                remainingDebt: 4500000,
                transactionId: 1025,
                printerBloc: printerBloc,
              ),
            ),
          ),
        );

        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: const AddCustomerDialog(initialCustomer: sampleCustomer),
        );

        final _MockLanSyncBloc hostLanBloc = _MockLanSyncBloc();
        whenListen(
          hostLanBloc,
          const Stream<LanSyncState>.empty(),
          initialState: LanSyncState(
            snapshot: LanSyncRuntimeSnapshot(
              config: const LanSyncConfig(
                role: LanSyncRole.host,
                deviceId: 'host-1',
                deviceName: 'Kasir Utama Depan Pintu',
                storeId: 'store-1',
                hostId: 'host-1',
                hostName: 'Kasir Utama Depan Pintu',
                hostIp: '192.168.100.245',
                hostPort: 8765,
              ),
              status: LanSyncConnectionStatus.hosting,
              pairingPayload: const PairingPayload(
                storeId: 'store-1',
                hostId: 'host-1',
                hostName: 'Kasir Utama Depan Pintu',
                ip: '192.168.100.245',
                port: 8765,
                token: '889900',
                storeKeyBase64: 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=',
              ),
              connectedPeerCount: 2,
              peers: <SyncPeerInfo>[
                SyncPeerInfo(
                  deviceId: 'client-1',
                  deviceName: 'Kasir Pembantu Lantai 2 Belakang',
                  pairedAt: now,
                  lastSeenAt: now,
                ),
              ],
            ),
          ),
        );
        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: BlocProvider<LanSyncBloc>.value(
            value: hostLanBloc,
            child: const Scaffold(
              body: Column(
                children: <Widget>[
                  LanSyncStatusBanner(),
                  Expanded(child: LanSyncSettingsSheet()),
                ],
              ),
            ),
          ),
        );

        final _MockLanSyncBloc clientLanBloc = _MockLanSyncBloc();
        whenListen(
          clientLanBloc,
          const Stream<LanSyncState>.empty(),
          initialState: LanSyncState(
            snapshot: LanSyncRuntimeSnapshot(
              config: const LanSyncConfig(
                role: LanSyncRole.client,
                deviceId: 'client-1',
                deviceName: 'Kasir Pembantu 2',
                storeId: 'store-1',
                hostId: 'host-1',
                hostName: 'Kasir Utama Depan Pintu',
                hostIp: '192.168.100.245',
                hostPort: 8765,
              ),
              status: LanSyncConnectionStatus.connected,
              pendingOutboxCount: 3,
              hostPrinterStatus: const HostPrinterStatus(
                isConnected: true,
                printerName: 'Thermal Bluetooth RPP02N 58mm',
              ),
              lastSyncedAt: now,
            ),
          ),
        );
        await pumpAtViewport(
          tester,
          size: size,
          textScale: scale,
          child: BlocProvider<LanSyncBloc>.value(
            value: clientLanBloc,
            child: const Scaffold(
              body: Column(
                children: <Widget>[
                  LanSyncStatusBanner(),
                  LanSyncReadOnlyBanner(),
                  Expanded(child: LanSyncSettingsSheet()),
                ],
              ),
            ),
          ),
        );

        final _MockBackupBloc busyBackupBloc = _MockBackupBloc();
        whenListen(
          busyBackupBloc,
          const Stream<BackupState>.empty(),
          initialState: const BackupState(
            isBusy: true,
            activeOperation: BackupOperation.cloudRestore,
          ),
        );
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              size: size,
              textScaler: TextScaler.linear(scale),
            ),
            child: MaterialApp(
              theme: AppTheme.light(),
              locale: const Locale('id'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: BlocProvider<BackupBloc>.value(
                value: busyBackupBloc,
                child: const BackupProgressDialog(),
              ),
            ),
          ),
        );
        await tester.pump();
      });
    });
  }
}
