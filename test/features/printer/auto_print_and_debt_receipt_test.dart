import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:easy_thermal_printer/easy_thermal_printer.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pos_app_mobile/core/database/app_database.dart';
import 'package:pos_app_mobile/core/sharing/pos_share_helper.dart';
import 'package:pos_app_mobile/core/theme/app_theme.dart';
import 'package:pos_app_mobile/features/debts/domain/entities/customer.dart';
import 'package:pos_app_mobile/features/history/presentation/widgets/history_ledger_widgets.dart';
import 'package:pos_app_mobile/features/printer/data/mappers/receipt_builder_mapper.dart';
import 'package:pos_app_mobile/features/printer/domain/entities/printer_device.dart';
import 'package:pos_app_mobile/features/printer/presentation/bloc/printer_bloc.dart';
import 'package:pos_app_mobile/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:pos_app_mobile/features/settings/domain/entities/app_settings.dart';
import 'package:pos_app_mobile/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:pos_app_mobile/features/settings/presentation/widgets/settings_sheets.dart';
import 'package:pos_app_mobile/l10n/generated/app_localizations.dart';
import 'package:pos_app_mobile/l10n/generated/app_localizations_id.dart';

class _MockPrinterBloc extends MockBloc<PrinterEvent, PrinterState>
    implements PrinterBloc {}

class _MockSettingsBloc extends MockBloc<SettingsEvent, SettingsState>
    implements SettingsBloc {}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
    registerFallbackValue(const SettingsStarted());
    registerFallbackValue(const PrinterInitialized());
  });

  const StoreProfile store = StoreProfile(
    name: 'Toko Sumber Rezeki',
    address: 'Jl. Merdeka No. 12',
    phone: '081234567890',
    receiptFooter: 'Terima kasih sudah berbelanja!',
  );

  test('SettingsRepositoryImpl persists and reloads autoPrintReceipt', () async {
    final AppDatabase db = AppDatabase.inMemory();
    addTearDown(db.close);
    final SettingsRepositoryImpl repo = SettingsRepositoryImpl(db);

    expect((await repo.getSettings()).autoPrintReceipt, isFalse);

    await repo.saveAutoPrintReceipt(true);
    expect((await repo.getSettings()).autoPrintReceipt, isTrue);

    await repo.saveAutoPrintReceipt(false);
    expect((await repo.getSettings()).autoPrintReceipt, isFalse);
  });

  test('ReceiptBuilderMapper builds 58mm & 80mm debt repayment receipts', () {
    final DebtPaymentReceiptData partial = DebtPaymentReceiptData(
      paymentId: 10,
      customerName: 'Bu Sari',
      amount: 25000,
      createdAt: DateTime(2026, 12, 17, 15, 30),
      note: 'Transfer BCA',
      remainingDebt: 15000,
      transactionId: 42,
    );
    final DebtPaymentReceiptData paidOff = DebtPaymentReceiptData(
      paymentId: 11,
      customerName: 'Bu Sari',
      amount: 15000,
      createdAt: DateTime(2026, 12, 17, 16, 0),
      remainingDebt: 0,
      transactionId: 42,
    );

    final ReceiptSectionText s58 = ReceiptBuilderMapper.buildDebtPaymentReceipt(
      payment: partial,
      store: store,
      paperWidth: PrinterPaperWidth.mm58,
    );
    final ReceiptSectionText s80 = ReceiptBuilderMapper.buildDebtPaymentReceipt(
      payment: paidOff,
      store: store,
      paperWidth: PrinterPaperWidth.mm80,
    );

    final String content58 = s58.getContent(0, null, 32);
    final String content80 = s80.getContent(0, null, 48);

    expect(content58, contains('BUKTI PEMBAYARAN PIUTANG'));
    expect(content58, contains('Bu Sari'));
    expect(content58, contains('Rp25.000'));
    expect(content58, contains('Rp15.000'));
    expect(content58, contains('Transfer BCA'));

    expect(content80, contains('BUKTI PEMBAYARAN PIUTANG'));
    expect(content80, contains('LUNAS'));
  });

  test('PosShareHelper formats WhatsApp debt repayment receipt message', () {
    final AppLocalizations l10n = AppLocalizationsId();
    final String msg = PosShareHelper.buildDebtPaymentReceiptMessage(
      l10n: l10n,
      payment: DebtPaymentReceiptData(
        paymentId: 10,
        customerName: 'Pak Budi',
        amount: 50000,
        createdAt: DateTime(2026, 12, 17, 15, 30),
        note: 'Tunai',
        remainingDebt: 0,
        transactionId: 12,
      ),
      storeProfile: store,
    );

    expect(msg, contains('BUKTI PEMBAYARAN PIUTANG'));
    expect(msg, contains('Toko Sumber Rezeki'));
    expect(msg, contains('Pak Budi'));
    expect(msg, contains('#000012'));
    expect(msg, contains('50.000'));
    expect(msg, contains('LUNAS'));
    expect(msg, contains('Tunai'));
  });

  testWidgets(
    'DebtPaymentDetailSheet shares receipt text and dispatches thermal print with inline feedback',
    (WidgetTester tester) async {
      final _MockPrinterBloc printerBloc = _MockPrinterBloc();
      final StreamController<PrinterState> printerStream =
          StreamController<PrinterState>.broadcast();
      addTearDown(printerStream.close);

      whenListen(
        printerBloc,
        printerStream.stream,
        initialState: const PrinterState(isConnected: true),
      );

      String? sharedText;
      final DebtPaymentRecord payment = DebtPaymentRecord(
        id: 7,
        debtId: 3,
        amount: 30000,
        note: 'Cicilan 2',
        createdAt: DateTime(2026, 12, 17, 14, 0),
        customerName: 'Bu Sari',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BlocProvider<PrinterBloc>.value(
            value: printerBloc,
            child: Scaffold(
              body: DebtPaymentDetailSheet(
                payment: payment,
                storeProfile: store,
                remainingDebt: 20000,
                transactionId: 99,
                printerBloc: printerBloc,
                onShare: ({
                  required String text,
                  required String subject,
                  Rect? sharePositionOrigin,
                }) async {
                  sharedText = text;
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Detail Pelunasan'), findsOneWidget);
      expect(find.text('Bukti Pembayaran Piutang'), findsOneWidget);
      expect(find.text('#000099'), findsOneWidget);

      await tester.tap(find.text('Bagikan'));
      await tester.pumpAndSettle();
      expect(sharedText, isNotNull);
      expect(sharedText, contains('Bu Sari'));
      expect(sharedText, contains('30.000'));
      expect(sharedText, contains('20.000'));

      await tester.tap(find.text('Cetak'));
      await tester.pump();
      verify(
        () => printerBloc.add(
          any(that: isA<PrinterDebtPaymentPrintRequested>()),
        ),
      ).called(1);

      printerStream.add(
        const PrinterState(
          isConnected: true,
          feedbackType: PrinterFeedbackType.printed,
          feedbackNonce: 1,
        ),
      );
      await tester.pump();
      expect(find.text('Berhasil print!'), findsOneWidget);
    },
  );

  testWidgets(
    'PrinterSheet toggles auto-print and dispatches SettingsAutoPrintToggled',
    (WidgetTester tester) async {
      final _MockPrinterBloc printerBloc = _MockPrinterBloc();
      final _MockSettingsBloc settingsBloc = _MockSettingsBloc();

      whenListen(
        printerBloc,
        const Stream<PrinterState>.empty(),
        initialState: const PrinterState(),
      );
      whenListen(
        settingsBloc,
        const Stream<SettingsState>.empty(),
        initialState: const SettingsState(
          data: AppSettingsData(autoPrintReceipt: false),
          isLoaded: true,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<PrinterBloc>.value(value: printerBloc),
              BlocProvider<SettingsBloc>.value(value: settingsBloc),
            ],
            child: const Scaffold(body: PrinterSheet()),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Cetak Struk Otomatis'), findsOneWidget);
      await tester.tap(find.byType(SwitchListTile));
      await tester.pump();

      verify(
        () => settingsBloc.add(const SettingsAutoPrintToggled(true)),
      ).called(1);
    },
  );
}
