import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pos_app_mobile/core/theme/app_theme.dart';
import 'package:pos_app_mobile/core/widgets/barcode_scanner_sheet.dart';
import 'package:pos_app_mobile/features/cashier/presentation/bloc/cart_bloc.dart';
import 'package:pos_app_mobile/features/cashier/presentation/bloc/catalog_bloc.dart';
import 'package:pos_app_mobile/features/cashier/presentation/bloc/checkout_bloc.dart';
import 'package:pos_app_mobile/features/cashier/presentation/pages/cashier_page.dart';
import 'package:pos_app_mobile/features/categories/domain/entities/category.dart';
import 'package:pos_app_mobile/features/categories/presentation/bloc/categories_bloc.dart';
import 'package:pos_app_mobile/features/debts/domain/repositories/debt_repository.dart';
import 'package:pos_app_mobile/features/printer/presentation/bloc/printer_bloc.dart';
import 'package:pos_app_mobile/features/products/domain/entities/product.dart';
import 'package:pos_app_mobile/features/products/presentation/widgets/product_form_dialog.dart';
import 'package:pos_app_mobile/features/settings/domain/entities/app_settings.dart';
import 'package:pos_app_mobile/features/settings/domain/repositories/settings_repository.dart';
import 'package:pos_app_mobile/l10n/generated/app_localizations.dart';

class _MockCatalogBloc extends MockBloc<CatalogEvent, CatalogState>
    implements CatalogBloc {}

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
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
    registerFallbackValue(
      const CatalogBarcodeSubmitted(
        code: '',
        unknownAction: UnknownBarcodeAction.promptCreate,
      ),
    );
  });

  testWidgets(
    'CashierPage camera button triggers scanner and dispatches CatalogBarcodeSubmitted',
    (WidgetTester tester) async {
      final _MockCatalogBloc catalogBloc = _MockCatalogBloc();
      final _MockCartBloc cartBloc = _MockCartBloc();
      final _MockCheckoutBloc checkoutBloc = _MockCheckoutBloc();
      final _MockCategoriesBloc categoriesBloc = _MockCategoriesBloc();
      final _MockPrinterBloc printerBloc = _MockPrinterBloc();
      final _MockDebtRepository debtRepo = _MockDebtRepository();
      final _MockSettingsRepository settingsRepo = _MockSettingsRepository();

      when(settingsRepo.getSettings).thenAnswer(
        (_) async => const AppSettingsData(
          unknownBarcodeAction: UnknownBarcodeAction.promptCreate,
        ),
      );
      whenListen(
        catalogBloc,
        const Stream<CatalogState>.empty(),
        initialState: const CatalogState(isLoading: false),
      );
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
        initialState: const CategoriesState(isLoading: false),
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
              BlocProvider<CatalogBloc>.value(value: catalogBloc),
              BlocProvider<CartBloc>.value(value: cartBloc),
              BlocProvider<CheckoutBloc>.value(value: checkoutBloc),
              BlocProvider<CategoriesBloc>.value(value: categoriesBloc),
              BlocProvider<PrinterBloc>.value(value: printerBloc),
            ],
            child: CashierPage(
              debtRepository: debtRepo,
              settingsRepository: settingsRepo,
              onScanBarcode: (_) async => '8991234567890',
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.byIcon(Icons.qr_code_scanner_rounded));
      await tester.pumpAndSettle();

      verify(
        () => catalogBloc.add(
          const CatalogBarcodeSubmitted(
            code: '8991234567890',
            unknownAction: UnknownBarcodeAction.promptCreate,
          ),
        ),
      ).called(1);
    },
  );

  testWidgets(
    'ProductFormDialog barcode scan button fills barcode field and submits it',
    (WidgetTester tester) async {
      ProductInput? submitted;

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
                  submitted = await ProductFormDialog.show(
                    context,
                    categories: const <Category>[
                      Category(id: 1, name: 'minuman'),
                    ],
                    title: 'Tambah Produk',
                    onScanBarcode: (_) async => '8990001112223',
                  );
                },
                child: const Text('Open Form'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Form'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'Air Mineral 600ml');
      await tester.tap(find.byIcon(Icons.qr_code_scanner_rounded));
      await tester.pumpAndSettle();
      expect(find.text('8990001112223'), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(2), '4000');
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(submitted, isNotNull);
      expect(submitted!.barcode, '8990001112223');
      expect(submitted!.name, 'Air Mineral 600ml');
      expect(submitted!.price, 4000);
    },
  );

  testWidgets(
    'BarcodeScannerSheet renders controls and returns manualEntrySentinel on Ketik Manual',
    (WidgetTester tester) async {
      String? popResult;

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
                  popResult = await showModalBottomSheet<String>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => BarcodeScannerSheet(
                      showManualFallback: true,
                      cameraBuilder: (_) => const ColoredBox(
                        color: Colors.black,
                      ),
                    ),
                  );
                },
                child: const Text('Scan'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Scan'));
      await tester.pumpAndSettle();

      expect(find.text('Scan Barcode'), findsOneWidget);
      expect(find.text('Arahkan kamera ke barcode produk'), findsOneWidget);
      expect(find.text('Ketik Manual'), findsOneWidget);

      await tester.tap(find.text('Ketik Manual'));
      await tester.pumpAndSettle();

      expect(popResult, BarcodeScannerSheet.manualEntrySentinel);
    },
  );
}
