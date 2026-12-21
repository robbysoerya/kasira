import 'dart:async';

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
import 'package:pos_app_mobile/features/debts/presentation/bloc/debts_bloc.dart';
import 'package:pos_app_mobile/features/debts/presentation/pages/debts_page.dart';
import 'package:pos_app_mobile/features/settings/domain/entities/app_settings.dart';
import 'package:pos_app_mobile/features/settings/domain/repositories/settings_repository.dart';
import 'package:pos_app_mobile/l10n/generated/app_localizations.dart';

class _MockDebtsBloc extends MockBloc<DebtsEvent, DebtsState>
    implements DebtsBloc {}

class _MockCashierRepository extends Mock implements CashierRepository {}

class _MockSettingsRepository extends Mock implements SettingsRepository {}

void main() {
  setUpAll(() {
    registerFallbackValue(const DebtsStarted());
    registerFallbackValue(const DebtsFilterChanged(CustomerDebtFilter.all));
    registerFallbackValue(const DebtCustomerSelected(null));
  });

  test(
      'DebtsBloc filters active vs paid customers in SQLite and sets isLoadingDetail cleanly',
      () async {
    final AppDatabase db = AppDatabase.inMemory();
    final CashierRepositoryImpl cashierRepo = CashierRepositoryImpl(db);
    final DebtRepositoryImpl debtRepo = DebtRepositoryImpl(db);
    final DebtsBloc bloc = DebtsBloc(repository: debtRepo);
    addTearDown(() async {
      await bloc.close();
      await db.close();
    });

    final Customer debtor =
        (await debtRepo.addCustomer(name: 'Pak Joko', phone: '08111'))
            .dataOrNull!;
    await debtRepo.addCustomer(name: 'Bu Rina', phone: '08222');

    await cashierRepo.createDebtCheckout(
      total: 40000,
      downPayment: 0,
      customer: debtor,
      items: const <CartItem>[
        CartItem(
          cartItemId: 'c1',
          productId: 'c1',
          name: 'Minyak',
          price: 40000,
          qty: 1,
          isCustom: true,
        ),
      ],
    );

    bloc.add(const DebtsStarted());
    await bloc.stream.firstWhere((DebtsState s) => !s.isLoading);
    expect(bloc.state.customers.length, 2);
    expect(bloc.state.customers.first.unpaidDebtCount, 1);

    // Filter active debtors only
    bloc.add(const DebtsFilterChanged(CustomerDebtFilter.active));
    await bloc.stream.firstWhere(
      (DebtsState s) => !s.isLoading && s.filter == CustomerDebtFilter.active,
    );
    expect(bloc.state.customers.length, 1);
    expect(bloc.state.customers.first.customer.name, 'Pak Joko');

    // Filter paid customers only
    bloc.add(const DebtsFilterChanged(CustomerDebtFilter.paid));
    await bloc.stream.firstWhere(
      (DebtsState s) => !s.isLoading && s.filter == CustomerDebtFilter.paid,
    );
    expect(bloc.state.customers.length, 1);
    expect(bloc.state.customers.first.customer.name, 'Bu Rina');

    // Selecting a customer emits isLoadingDetail=true then loads debts cleanly
    bloc.add(DebtCustomerSelected(debtor));
    final DebtsState loadedDetail = await bloc.stream.firstWhere(
      (DebtsState s) =>
          s.selectedCustomer?.id == debtor.id && !s.isLoadingDetail,
    );
    expect(loadedDetail.selectedCustomerDebts.length, 1);
    expect(loadedDetail.selectedOutstanding, 40000);
  });

  group('DebtsPage UI', () {
    late _MockDebtsBloc debtsBloc;
    late _MockCashierRepository cashierRepository;
    late _MockSettingsRepository settingsRepository;

    const Customer sampleCustomer = Customer(
      id: 1,
      name: 'Toko Sumber Makmur',
      phone: '081234567890',
    );

    setUp(() {
      debtsBloc = _MockDebtsBloc();
      cashierRepository = _MockCashierRepository();
      settingsRepository = _MockSettingsRepository();

      when(() => settingsRepository.getSettings())
          .thenAnswer((_) async => const AppSettingsData());
    });

    Widget buildHarness() {
      return MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('id'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider<DebtsBloc>.value(
          value: debtsBloc,
          child: DebtsPage(
            cashierRepository: cashierRepository,
            settingsRepository: settingsRepository,
          ),
        ),
      );
    }

    testWidgets(
        'customer list shows filter pills, unpaid bill count, age cue, and Reset Filter CTA',
        (WidgetTester tester) async {
      final StreamController<DebtsState> states =
          StreamController<DebtsState>.broadcast();
      addTearDown(states.close);

      whenListen(
        debtsBloc,
        states.stream,
        initialState: const DebtsState(
          isLoading: false,
          totalReceivables: 150000,
          activeDebtCustomerCount: 1,
          customers: <CustomerWithDebtSummary>[
            CustomerWithDebtSummary(
              customer: sampleCustomer,
              outstandingAmount: 150000,
              severity: DebtAgeSeverity.danger,
              unpaidDebtCount: 2,
              oldestUnpaidDays: 35,
            ),
          ],
        ),
      );

      await tester.pumpWidget(buildHarness());
      await tester.pumpAndSettle();

      expect(find.text('Ada Hutang'), findsOneWidget);
      expect(find.textContaining('2 tagihan'), findsOneWidget);
      expect(find.textContaining('35 hr'), findsOneWidget);

      await tester.tap(find.text('Ada Hutang'));
      await tester.pump();
      verify(
        () => debtsBloc.add(const DebtsFilterChanged(CustomerDebtFilter.active)),
      ).called(1);

      // Empty filtered list shows Reset Filter CTA
      states.add(
        const DebtsState(
          isLoading: false,
          filter: CustomerDebtFilter.paid,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Reset Filter'), findsOneWidget);
    });

    testWidgets(
        'detail view prevents false Semua Lunas flash while loading, hides aging bar on paid debts, and previews payment remaining',
        (WidgetTester tester) async {
      final StreamController<DebtsState> states =
          StreamController<DebtsState>.broadcast();
      addTearDown(states.close);

      // 1. Loading state must NOT flash "Semua Lunas"
      whenListen(
        debtsBloc,
        states.stream,
        initialState: const DebtsState(
          isLoading: false,
          selectedCustomer: sampleCustomer,
          isLoadingDetail: true,
        ),
      );

      await tester.pumpWidget(buildHarness());
      await tester.pump();

      expect(find.text('Semua Lunas'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // 2. Loaded state with 1 paid (old) + 1 unpaid debt
      final DateTime now = DateTime.now();
      final Debt oldPaidDebt = Debt(
        id: 1,
        customerId: 1,
        transactionId: 10,
        amount: 50000,
        paidAmount: 50000,
        status: DebtStatus.paid,
        createdAt: now.subtract(const Duration(days: 45)),
      );
      final Debt activeDebt = Debt(
        id: 2,
        customerId: 1,
        transactionId: 11,
        amount: 100000,
        paidAmount: 20000,
        status: DebtStatus.partial,
        createdAt: now.subtract(const Duration(days: 10)),
      );

      states.add(
        DebtsState(
          isLoading: false,
          selectedCustomer: sampleCustomer,
          isLoadingDetail: false,
          selectedCustomerDebts: <Debt>[oldPaidDebt, activeDebt],
        ),
      );
      await tester.pumpAndSettle();

      // Only the unpaid debt shows an aging LinearProgressIndicator (paid debt hides it)
      expect(find.byType(LinearProgressIndicator), findsOneWidget);

      // Detail filter pills allow filtering to Paid only -> zero aging bars
      expect(find.text('Belum Lunas (1)'), findsOneWidget);
      expect(find.text('Lunas (1)'), findsOneWidget);
      await tester.tap(find.text('Lunas (1)'));
      await tester.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator), findsNothing);

      // Switch back to Unpaid and open payment dialog to verify live preview
      await tester.tap(find.text('Belum Lunas (1)'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Bayar Hutang'));
      await tester.pumpAndSettle();

      // Tap 50% -> 40,000 entered, remaining after payment is 40,000
      await tester.tap(find.text('50%'));
      await tester.pumpAndSettle();
      expect(find.text('Sisa setelah bayar'), findsOneWidget);
      expect(find.text(AppFormatters.currency(40000)), findsOneWidget);

      // Tap Lunas -> shows "Lunas!" preview
      await tester.tap(find.text('Lunas').last);
      await tester.pumpAndSettle();
      expect(find.text('Lunas!'), findsOneWidget);
    });
  });
}
