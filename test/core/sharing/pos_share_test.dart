import 'dart:async';
import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pos_app_mobile/core/error/failures.dart';
import 'package:pos_app_mobile/core/formatting/formatters.dart';
import 'package:pos_app_mobile/core/sharing/pos_share_helper.dart';
import 'package:pos_app_mobile/core/theme/app_theme.dart';
import 'package:pos_app_mobile/features/cashier/domain/repositories/cashier_repository.dart';
import 'package:pos_app_mobile/features/cashier/presentation/widgets/receipt_dialog.dart';
import 'package:pos_app_mobile/features/debts/domain/entities/customer.dart';
import 'package:pos_app_mobile/features/debts/presentation/bloc/debts_bloc.dart';
import 'package:pos_app_mobile/features/debts/presentation/pages/debts_page.dart';
import 'package:pos_app_mobile/features/printer/domain/entities/printer_device.dart';
import 'package:pos_app_mobile/features/printer/presentation/bloc/printer_bloc.dart';
import 'package:pos_app_mobile/features/settings/domain/entities/app_settings.dart';
import 'package:pos_app_mobile/features/settings/domain/repositories/settings_repository.dart';
import 'package:pos_app_mobile/l10n/generated/app_localizations.dart';
import 'package:pos_app_mobile/l10n/generated/app_localizations_id.dart';

class _MockPrinterBloc extends MockBloc<PrinterEvent, PrinterState>
    implements PrinterBloc {}

class _MockDebtsBloc extends MockBloc<DebtsEvent, DebtsState>
    implements DebtsBloc {}

class _MockCashierRepository extends Mock implements CashierRepository {}

class _MockSettingsRepository extends Mock implements SettingsRepository {}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  group('PosShareHelper message formatting', () {
    final AppLocalizations l10n = AppLocalizationsId();
    const StoreProfile store = StoreProfile(
      name: 'Warung Berkah',
      address: 'Jl. Merdeka 10',
      phone: '081299998888',
      receiptFooter: 'Terima kasih sudah mampir!',
    );

    test('builds receipt caption with transaction ID, store name, and total',
        () {
      final ReceiptData receipt = ReceiptData(
        transactionId: 42,
        createdAt: DateTime(2026, 12, 17, 14, 30),
        total: 36000,
        payment: 50000,
        change: 14000,
        paymentType: PaymentMethodType.cash,
        items: const <ReceiptLineItem>[
          ReceiptLineItem(
            productId: '1',
            name: 'Kopi Susu',
            price: 12000,
            qty: 3,
          ),
        ],
      );

      final String caption = PosShareHelper.buildReceiptShareCaption(
        l10n: l10n,
        receipt: receipt,
        storeProfile: store,
      );

      expect(caption, contains('#000042'));
      expect(caption, contains('Warung Berkah'));
      expect(caption, contains(AppFormatters.currency(36000)));
    });

    test('builds debt reminder with itemized bills, truncation count, and phone',
        () {
      const Customer customer = Customer(
        id: 1,
        name: 'Pak Slamet',
        phone: '08123456',
      );
      final List<Debt> debts = List<Debt>.generate(
        4,
        (int i) => Debt(
          id: i + 1,
          customerId: 1,
          transactionId: 100 + i,
          amount: 25000,
          paidAmount: 0,
          status: DebtStatus.pending,
          createdAt: DateTime(2026, 12, 10 + i),
        ),
      );

      final String message = PosShareHelper.buildDebtReminderMessage(
        l10n: l10n,
        customer: customer,
        unpaidDebts: debts,
        totalOutstanding: 100000,
        storeProfile: store,
        maxListedBills: 2,
      );

      expect(message, contains('Halo Pak Slamet,'));
      expect(message, contains('#000100'));
      expect(message, contains('#000101'));
      expect(message, isNot(contains('#000102')));
      expect(message, contains('...dan 2 tagihan lainnya'));
      expect(message, contains(AppFormatters.currency(100000)));
      expect(message, contains('Warung Berkah (081299998888)'));
    });

    test('caps capture pixelRatio on very tall receipts to prevent OOM', () {
      expect(
        PosShareHelper.computeSafeCapturePixelRatio(const Size(360, 600)),
        3.0,
      );
      final double tallRatio = PosShareHelper.computeSafeCapturePixelRatio(
        const Size(360, 2000),
      );
      expect(tallRatio, closeTo(1.6, 0.01));
      expect(2000 * tallRatio, lessThanOrEqualTo(3200.1));

      // Floor never drops below 1.0 even on extreme lengths
      expect(
        PosShareHelper.computeSafeCapturePixelRatio(const Size(360, 5000)),
        1.0,
      );
    });
  });

  testWidgets('ReceiptDialog captures valid PNG bytes and shares digital receipt',
      (WidgetTester tester) async {
    final _MockPrinterBloc printerBloc = _MockPrinterBloc();
    whenListen(
      printerBloc,
      const Stream<PrinterState>.empty(),
      initialState: const PrinterState(),
    );

    Uint8List? capturedBytes;
    String? capturedFileName;
    String? capturedCaption;

    final ReceiptData receipt = ReceiptData(
      transactionId: 42,
      createdAt: DateTime(2026, 12, 17, 14, 30),
      total: 36000,
      payment: 50000,
      change: 14000,
      paymentType: PaymentMethodType.cash,
      items: const <ReceiptLineItem>[
        ReceiptLineItem(
          productId: '1',
          name: 'Kopi Susu',
          price: 12000,
          qty: 3,
        ),
      ],
    );
    const StoreProfile store = StoreProfile(
      name: 'Warung Berkah',
      address: 'Jl. Merdeka 10',
      phone: '081299998888',
      receiptFooter: 'Terima kasih sudah mampir!',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('id'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider<PrinterBloc>.value(
            value: printerBloc,
            child: ReceiptDialog(
              receipt: receipt,
              storeProfile: store,
              title: 'Transaksi Berhasil',
              onShareReceipt: ({
                required Uint8List bytes,
                required String fileName,
                required String caption,
                Rect? sharePositionOrigin,
              }) async {
                capturedBytes = bytes;
                capturedFileName = fileName;
                capturedCaption = caption;
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Digital receipt renders store branding, cash stamp, item summary & footer
    expect(find.text('Warung Berkah'), findsOneWidget);
    expect(find.text('Terima kasih sudah mampir!'), findsOneWidget);
    expect(find.text('Tunai · Lunas'), findsOneWidget);
    expect(find.text('1 item · 3 pcs'), findsOneWidget);
    expect(find.text('Bagikan'), findsOneWidget);

    // Line-item subtotal aligns flush right with receipt summary totals
    final Finder subtotalFinder = find.text(AppFormatters.currency(36000));
    expect(subtotalFinder, findsNWidgets(2)); // line item + total row
    final double lineItemRight = tester.getTopRight(subtotalFinder.first).dx;
    final double totalRowRight = tester.getTopRight(subtotalFinder.last).dx;
    expect(lineItemRight, closeTo(totalRowRight, 0.5));

    await tester.runAsync(() async {
      await tester.tap(find.text('Bagikan'));
      await tester.pump();
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();

    expect(capturedFileName, 'struk_000042.png');
    expect(capturedCaption, contains('#000042'));
    expect(capturedBytes, isNotNull);
    // Verify valid PNG magic header: 0x89 0x50 0x4E 0x47
    expect(capturedBytes!.length, greaterThan(100));
    expect(capturedBytes!.sublist(0, 4), <int>[0x89, 0x50, 0x4E, 0x47]);
  });

  testWidgets(
      'ReceiptDialog surfaces inline printer feedback, clean debt labels, and tap-to-copy txn ID',
      (WidgetTester tester) async {
    final _MockPrinterBloc printerBloc = _MockPrinterBloc();
    final StreamController<PrinterState> printerStream =
        StreamController<PrinterState>.broadcast();
    addTearDown(printerStream.close);

    whenListen(
      printerBloc,
      printerStream.stream,
      initialState: const PrinterState(),
    );

    final ReceiptData debtReceipt = ReceiptData(
      transactionId: 99,
      createdAt: DateTime(2026, 12, 17, 15, 0),
      total: 50000,
      payment: 15000,
      change: 0,
      paymentType: PaymentMethodType.debt,
      items: const <ReceiptLineItem>[],
      customerName: null,
    );
    const StoreProfile store = StoreProfile(
      name: 'Warung Berkah',
      address: '',
      phone: '',
      receiptFooter: '',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('id'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider<PrinterBloc>.value(
            value: printerBloc,
            child: ReceiptDialog(
              receipt: debtReceipt,
              storeProfile: store,
              title: 'Detail #000099',
              isReprint: true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // No dangling em-dash when customerName is null
    expect(find.text('Hutang'), findsOneWidget);
    expect(find.textContaining('Hutang —'), findsNothing);

    // Clean remaining debt value with no duplicate "Sisa ... (Hutang)"
    expect(find.text('Sisa Hutang'), findsOneWidget);
    expect(find.text(AppFormatters.currency(35000)), findsOneWidget);
    expect(find.textContaining('(Hutang)'), findsNothing);

    // Tap transaction number shows inline copied banner
    await tester.tap(find.text('#000099'));
    await tester.pumpAndSettle();
    expect(find.text('Nomor struk disalin'), findsOneWidget);

    // Printer error & success surface directly inside dialog (not obscured behind barrier)
    printerStream.add(
      const PrinterState(
        feedbackType: PrinterFeedbackType.error,
        failure: PrinterFailure('Printer tidak terhubung.'),
        feedbackNonce: 1,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Printer tidak terhubung.'), findsOneWidget);

    printerStream.add(
      const PrinterState(
        feedbackType: PrinterFeedbackType.printed,
        feedbackNonce: 2,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Berhasil print!'), findsOneWidget);
  });

  testWidgets(
      'DebtsPage opens payment reminder preview sheet and invokes share callback',
      (WidgetTester tester) async {
    final _MockDebtsBloc debtsBloc = _MockDebtsBloc();
    final _MockCashierRepository cashierRepo = _MockCashierRepository();
    final _MockSettingsRepository settingsRepo = _MockSettingsRepository();

    when(() => settingsRepo.getSettings()).thenAnswer(
      (_) async => const AppSettingsData(
        storeName: 'Toko Amanah',
        storePhone: '081300001111',
      ),
    );

    const Customer customer = Customer(
      id: 5,
      name: 'Ibu Dewi',
      phone: '081255556666',
    );
    final Debt unpaid = Debt(
      id: 1,
      customerId: 5,
      transactionId: 77,
      amount: 80000,
      paidAmount: 20000,
      status: DebtStatus.partial,
      createdAt: DateTime(2026, 12, 15),
    );

    whenListen(
      debtsBloc,
      const Stream<DebtsState>.empty(),
      initialState: DebtsState(
        isLoading: false,
        selectedCustomer: customer,
        selectedCustomerDebts: <Debt>[unpaid],
      ),
    );

    String? sharedText;
    String? sharedSubject;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('id'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider<DebtsBloc>.value(
          value: debtsBloc,
          child: DebtsPage(
            cashierRepository: cashierRepo,
            settingsRepository: settingsRepo,
            onShareReminder: ({
              required String text,
              required String subject,
              Rect? sharePositionOrigin,
            }) async {
              sharedText = text;
              sharedSubject = subject;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pengingat'), findsOneWidget);
    await tester.tap(find.text('Pengingat'));
    await tester.pumpAndSettle();

    expect(find.text('Pengingat Piutang'), findsOneWidget);
    expect(find.text('Salin Pesan'), findsOneWidget);

    await tester.tap(find.text('Bagikan'));
    await tester.pumpAndSettle();

    expect(sharedSubject, contains('Ibu Dewi'));
    expect(sharedText, contains('Halo Ibu Dewi,'));
    expect(sharedText, contains('#000077'));
    expect(sharedText, contains(AppFormatters.currency(60000)));
    expect(sharedText, contains('Toko Amanah (081300001111)'));
  });
}
