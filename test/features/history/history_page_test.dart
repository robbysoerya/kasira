import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pos_app_mobile/core/database/app_database.dart';
import 'package:pos_app_mobile/core/formatting/formatters.dart';
import 'package:pos_app_mobile/core/theme/app_theme.dart';
import 'package:pos_app_mobile/features/cashier/data/repositories/cashier_repository_impl.dart';
import 'package:pos_app_mobile/features/cashier/domain/entities/cart_item.dart';
import 'package:pos_app_mobile/features/cashier/domain/repositories/cashier_repository.dart';
import 'package:pos_app_mobile/features/debts/data/repositories/debt_repository_impl.dart';
import 'package:pos_app_mobile/features/debts/domain/entities/customer.dart';
import 'package:pos_app_mobile/features/debts/domain/repositories/debt_repository.dart';
import 'package:pos_app_mobile/features/history/presentation/bloc/history_bloc.dart';
import 'package:pos_app_mobile/features/history/presentation/pages/history_page.dart';
import 'package:pos_app_mobile/features/printer/domain/entities/printer_device.dart';
import 'package:pos_app_mobile/features/printer/presentation/bloc/printer_bloc.dart';
import 'package:pos_app_mobile/features/settings/domain/entities/app_settings.dart';
import 'package:pos_app_mobile/features/settings/domain/repositories/settings_repository.dart';
import 'package:pos_app_mobile/l10n/generated/app_localizations.dart';

class _MockHistoryBloc extends MockBloc<HistoryEvent, HistoryState>
    implements HistoryBloc {}

class _MockCashierRepository extends Mock implements CashierRepository {}

class _MockDebtRepository extends Mock implements DebtRepository {}

class _MockSettingsRepository extends Mock implements SettingsRepository {}

class _MockPrinterBloc extends MockBloc<PrinterEvent, PrinterState>
    implements PrinterBloc {}

void main() {
  setUpAll(() {
    registerFallbackValue(const HistoryLoaded());
    registerFallbackValue(const HistoryDateRangeChanged());
    registerFallbackValue(const HistoryFilterChanged(HistoryFeedFilter.all));
    registerFallbackValue(
      PrinterClosingReportPrintRequested(
        report: ClosingReportData(
          periodLabel: 'Hari Ini',
          generatedAt: DateTime(2026),
          totalRevenue: 0,
          cashRevenue: 0,
          cashCount: 0,
          qrisRevenue: 0,
          qrisCount: 0,
          debtPaymentsCollected: 0,
          debtSalesTotal: 0,
          debtCount: 0,
          remainingDebt: 0,
          transactionCount: 0,
        ),
        store: const StoreProfile(
          name: '',
          address: '',
          phone: '',
          receiptFooter: '',
        ),
      ),
    );
  });

  test(
      'HistoryBloc auto-refreshes on new checkout with transactionCount, bestSellerName, and debt customer',
      () async {
    final AppDatabase db = AppDatabase.inMemory();
    final CashierRepositoryImpl cashierRepo = CashierRepositoryImpl(db);
    final DebtRepositoryImpl debtRepo = DebtRepositoryImpl(db);
    final HistoryBloc bloc = HistoryBloc(
      cashierRepository: cashierRepo,
      debtRepository: debtRepo,
    );
    addTearDown(() async {
      await bloc.close();
      await db.close();
    });

    bloc.add(const HistoryLoaded());
    await bloc.stream.firstWhere((HistoryState s) => !s.isLoading);
    expect(bloc.state.transactionCount, 0);
    expect(bloc.state.visibleEntries, isEmpty);

    // Record a debt checkout while HistoryBloc is already alive -> live stream reloads automatically
    final Customer customer = (await debtRepo.addCustomer(
      name: 'Ibu Sari',
      phone: '08123456',
    ))
        .dataOrNull!;

    await cashierRepo.createDebtCheckout(
      total: 50000,
      downPayment: 15000,
      customer: customer,
      items: const <CartItem>[
        CartItem(
          cartItemId: 'custom_1',
          productId: 'custom_1',
          name: 'Kopi Tubruk',
          price: 10000,
          qty: 5,
          isCustom: true,
        ),
      ],
    );

    final HistoryState refreshed = await bloc.stream.firstWhere(
      (HistoryState s) => s.transactionCount == 1 && s.visibleEntries.isNotEmpty,
    );

    expect(refreshed.totalRevenue, 15000);
    expect(refreshed.remainingDebt, 35000);
    expect(refreshed.bestSellerName, 'Kopi Tubruk');
    expect(refreshed.bestSellerQty, 5);
    final HistoryTransactionEntry txnEntry = refreshed.visibleEntries
        .whereType<HistoryTransactionEntry>()
        .first;
    expect(txnEntry.transaction.customerName, 'Ibu Sari');
  });

  test(
      'HistoryBloc computes accurate Cash/QRIS/Debt closing breakdown without double-counting DP',
      () async {
    final AppDatabase db = AppDatabase.inMemory();
    final CashierRepositoryImpl cashierRepo = CashierRepositoryImpl(db);
    final DebtRepositoryImpl debtRepo = DebtRepositoryImpl(db);
    final HistoryBloc bloc = HistoryBloc(
      cashierRepository: cashierRepo,
      debtRepository: debtRepo,
    );
    addTearDown(() async {
      await bloc.close();
      await db.close();
    });

    final Customer customer = (await debtRepo.addCustomer(
      name: 'Pak Anton',
      phone: '081999',
    ))
        .dataOrNull!;

    // 1. Cash sale: 30,000 (paid 50k, change 20k -> drawer +30k)
    await cashierRepo.createCashCheckout(
      total: 30000,
      payment: 50000,
      change: 20000,
      items: const <CartItem>[
        CartItem(
          cartItemId: 'c1',
          productId: 'c1',
          name: 'Teh',
          price: 15000,
          qty: 2,
          isCustom: true,
        ),
      ],
    );

    // 2. QRIS sale: 45,000 (digital -> NOT in cash drawer)
    await cashierRepo.createQrisCheckout(
      total: 45000,
      items: const <CartItem>[
        CartItem(
          cartItemId: 'c2',
          productId: 'c2',
          name: 'Gula',
          price: 45000,
          qty: 1,
          isCustom: true,
        ),
      ],
    );

    // 3. Debt sale: 50,000 with 15,000 DP (records 15k in debt_payments -> drawer +15k)
    await cashierRepo.createDebtCheckout(
      total: 50000,
      downPayment: 15000,
      customer: customer,
      items: const <CartItem>[
        CartItem(
          cartItemId: 'c3',
          productId: 'c3',
          name: 'Beras',
          price: 50000,
          qty: 1,
          isCustom: true,
        ),
      ],
    );

    // 4. Separate debt repayment: 10,000 (-> drawer +10k, remaining debt = 25k)
    final List<Debt> debts =
        await debtRepo.watchCustomerDebtsWithPayments(customer.id).first;
    await debtRepo.recordSinglePayment(
      debt: debts.first,
      amount: 10000,
      note: 'Cicilan 1',
    );

    bloc.add(const HistoryLoaded());
    final HistoryState s =
        await bloc.stream.firstWhere((HistoryState st) => !st.isLoading);

    expect(s.transactionCount, 3);
    expect(s.cashRevenue, 30000);
    expect(s.cashCount, 1);
    expect(s.qrisRevenue, 45000);
    expect(s.qrisCount, 1);
    expect(s.debtSalesTotal, 50000);
    expect(s.debtCount, 1);
    expect(s.debtPaymentsCollected, 25000); // 15k DP + 10k repayment
    expect(s.totalRevenue, 100000); // 30k + 45k + 25k
    expect(s.expectedCashInDrawer, 55000); // 30k cash + 25k debt payments
    expect(s.remainingDebt, 25000);
  });

  group('HistoryPage UI', () {
    late _MockHistoryBloc historyBloc;
    late _MockCashierRepository cashierRepository;
    late _MockDebtRepository debtRepository;
    late _MockSettingsRepository settingsRepository;

    setUp(() {
      historyBloc = _MockHistoryBloc();
      cashierRepository = _MockCashierRepository();
      debtRepository = _MockDebtRepository();
      settingsRepository = _MockSettingsRepository();

      when(() => settingsRepository.getSettings())
          .thenAnswer((_) async => const AppSettingsData());
      when(() => cashierRepository.getTransactionItems(any()))
          .thenAnswer((_) async => const <ReceiptLineItem>[]);
    });

    Widget buildHarness() {
      return MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('id'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider<HistoryBloc>.value(
          value: historyBloc,
          child: HistoryPage(
            cashierRepository: cashierRepository,
            debtRepository: debtRepository,
            settingsRepository: settingsRepository,
          ),
        ),
      );
    }

    testWidgets(
        'renders presets, tx count, best seller strip, day headers, debt customer/DP, and tappable payment sheet',
        (WidgetTester tester) async {
      final DateTime now = DateTime.now();
      final DateTime today = DateTime(now.year, now.month, now.day, 10, 30);
      final DateTime yesterday = today.subtract(const Duration(days: 1));

      final HistoryState state = HistoryState(
        startDate: yesterday,
        endDate: today,
        isLoading: false,
        totalRevenue: 250000,
        remainingDebt: 40000,
        transactionCount: 4,
        bestSeller: 'Beras Pandan Wangi (12)',
        bestSellerName: 'Beras Pandan Wangi',
        bestSellerQty: 12,
        largestTransaction: 120000,
        allEntries: <HistoryFeedEntry>[
          HistoryTransactionEntry(
            TransactionRecord(
              id: 7,
              createdAt: today,
              total: 60000,
              payment: 20000,
              change: 0,
              itemCount: 2,
              paymentType: PaymentMethodType.debt,
              customerName: 'Pak Hendra',
            ),
          ),
          HistoryDebtPaymentEntry(
            DebtPaymentRecord(
              id: 3,
              debtId: 1,
              amount: 25000,
              note: 'Transfer BCA',
              createdAt: yesterday,
              customerName: null,
            ),
          ),
        ],
      );

      whenListen(
        historyBloc,
        const Stream<HistoryState>.empty(),
        initialState: state,
      );

      await tester.pumpWidget(buildHarness());
      await tester.pumpAndSettle();

      // KPI header shows transaction count + dedicated Best Seller strip
      expect(find.text('4 transaksi'), findsOneWidget);
      expect(find.text('Beras Pandan Wangi'), findsOneWidget);
      expect(find.text('12 terjual'), findsOneWidget);

      // Date preset chips visible & functional
      expect(find.text('7 Hari'), findsOneWidget);
      expect(find.text('30 Hari'), findsOneWidget);
      await tester.tap(find.text('7 Hari'));
      await tester.pump();
      verify(() => historyBloc.add(any(that: isA<HistoryDateRangeChanged>())))
          .called(1);

      // Day section headers separate today and yesterday
      expect(find.text('Hari Ini'), findsWidgets); // preset + day header
      expect(find.text('Kemarin'), findsOneWidget);

      // Debt transaction shows customer name and DP cue
      expect(
        find.textContaining('Pak Hendra'),
        findsOneWidget,
      );
      expect(
        find.textContaining('DP ${AppFormatters.currency(20000)}'),
        findsOneWidget,
      );

      // Debt payment with null customerName uses localized fallback (not duplicate badge)
      expect(find.text('Pelanggan'), findsOneWidget);
      expect(find.text('Pelunasan'), findsOneWidget);

      // Tapping debt payment row opens detail bottom sheet
      final Finder customerRow = find.text('Pelanggan');
      await tester.ensureVisible(customerRow);
      await tester.pumpAndSettle();
      await tester.tap(customerRow);
      await tester.pumpAndSettle();
      expect(find.text('Detail Pelunasan'), findsOneWidget);
      expect(find.text('Transfer BCA'), findsOneWidget);
    });

    testWidgets('empty state offers 1-tap filter or period recovery CTA',
        (WidgetTester tester) async {
      final DateTime today = DateTime.now();
      whenListen(
        historyBloc,
        const Stream<HistoryState>.empty(),
        initialState: HistoryState(
          startDate: today,
          endDate: today,
          filter: HistoryFeedFilter.debtPayment,
          isLoading: false,
        ),
      );

      await tester.pumpWidget(buildHarness());
      await tester.pumpAndSettle();

      final Finder showAllBtn = find.text('Tampilkan Semua');
      expect(showAllBtn, findsOneWidget);
      await tester.ensureVisible(showAllBtn);
      await tester.pumpAndSettle();
      await tester.tap(showAllBtn);
      await tester.pump();
      verify(
        () => historyBloc.add(
          const HistoryFilterChanged(HistoryFeedFilter.all),
        ),
      ).called(1);
    });

    testWidgets(
        'Ringkasan Kasir sheet calculates live cash variance, shares summary, and prints Z-report',
        (WidgetTester tester) async {
      final _MockPrinterBloc printerBloc = _MockPrinterBloc();
      whenListen(
        printerBloc,
        const Stream<PrinterState>.empty(),
        initialState: const PrinterState(),
      );
      when(() => settingsRepository.getSettings()).thenAnswer(
        (_) async => const AppSettingsData(storeName: 'Toko Makmur'),
      );

      final DateTime today = DateTime.now();
      whenListen(
        historyBloc,
        const Stream<HistoryState>.empty(),
        initialState: HistoryState(
          startDate: today,
          endDate: today,
          isLoading: false,
          transactionCount: 4,
          totalRevenue: 100000,
          cashRevenue: 30000,
          cashCount: 2,
          qrisRevenue: 45000,
          qrisCount: 1,
          debtPaymentsCollected: 25000,
          debtSalesTotal: 50000,
          debtCount: 1,
          remainingDebt: 25000,
        ),
      );

      String? sharedText;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<HistoryBloc>.value(value: historyBloc),
              BlocProvider<PrinterBloc>.value(value: printerBloc),
            ],
            child: HistoryPage(
              cashierRepository: cashierRepository,
              debtRepository: debtRepository,
              settingsRepository: settingsRepository,
              onShareClosingReport: ({
                required String text,
                required String subject,
                Rect? sharePositionOrigin,
              }) async {
                sharedText = text;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Ringkasan Kasir bar
      expect(find.text('Ringkasan Kasir'), findsOneWidget);
      await tester.tap(find.text('Ringkasan Kasir'));
      await tester.pumpAndSettle();

      expect(find.text('Perkiraan Uang Tunai di Laci'), findsOneWidget);
      expect(find.text('Penjualan Tunai (2x)'), findsOneWidget);
      expect(find.text('Pembayaran QRIS (1x)'), findsOneWidget);
      expect(find.text(AppFormatters.currency(55000)), findsOneWidget);

      // Exact cash -> Cocok / Pas
      await tester.enterText(find.byType(TextField), '55000');
      await tester.pumpAndSettle();
      expect(find.text('Cocok / Pas'), findsOneWidget);

      // Short cash -> Selisih Kurang -Rp 5.000
      await tester.enterText(find.byType(TextField), '50000');
      await tester.pumpAndSettle();
      expect(
        find.text('Selisih Kurang -${AppFormatters.currency(5000)}'),
        findsOneWidget,
      );

      // Share invokes callback with variance included
      final Finder shareBtn = find.text('Bagikan');
      await tester.ensureVisible(shareBtn);
      await tester.tap(shareBtn);
      await tester.pumpAndSettle();
      expect(sharedText, contains('Toko Makmur'));
      expect(sharedText, contains(AppFormatters.currency(55000)));
      expect(sharedText, contains('Selisih Kurang'));

      // Print dispatches PrinterClosingReportPrintRequested
      final Finder printBtn = find.text('Cetak');
      await tester.ensureVisible(printBtn);
      await tester.tap(printBtn);
      await tester.pump();
      verify(
        () => printerBloc.add(
          any(that: isA<PrinterClosingReportPrintRequested>()),
        ),
      ).called(1);
    });
  });
}
