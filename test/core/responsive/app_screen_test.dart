import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pos_app_mobile/core/constants/app_breakpoints.dart';
import 'package:pos_app_mobile/core/extensions/context_extensions.dart';
import 'package:pos_app_mobile/core/responsive/app_screen.dart';
import 'package:pos_app_mobile/core/theme/app_theme.dart';
import 'package:pos_app_mobile/features/cashier/domain/entities/cart_item.dart';
import 'package:pos_app_mobile/features/cashier/presentation/bloc/cart_bloc.dart';
import 'package:pos_app_mobile/features/cashier/presentation/bloc/catalog_bloc.dart';
import 'package:pos_app_mobile/features/cashier/presentation/bloc/checkout_bloc.dart';
import 'package:pos_app_mobile/features/cashier/presentation/pages/cashier_page.dart';
import 'package:pos_app_mobile/features/categories/domain/entities/category.dart';
import 'package:pos_app_mobile/features/categories/presentation/bloc/categories_bloc.dart';
import 'package:pos_app_mobile/features/debts/domain/repositories/debt_repository.dart';
import 'package:pos_app_mobile/features/products/domain/entities/product.dart';
import 'package:pos_app_mobile/features/settings/domain/entities/app_settings.dart';
import 'package:pos_app_mobile/features/settings/domain/repositories/settings_repository.dart';
import 'package:pos_app_mobile/l10n/generated/app_localizations.dart';

class _MockCatalogBloc extends MockBloc<CatalogEvent, CatalogState>
    implements CatalogBloc {}

class _MockCartBloc extends MockBloc<CartEvent, CartState> implements CartBloc {}

class _MockCheckoutBloc extends MockBloc<CheckoutEvent, CheckoutState>
    implements CheckoutBloc {}

class _MockCategoriesBloc extends MockBloc<CategoriesEvent, CategoriesState>
    implements CategoriesBloc {}

class _MockDebtRepository extends Mock implements DebtRepository {}

class _MockSettingsRepository extends Mock implements SettingsRepository {}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  group('AppScreenConfig & AppScreenData across all breakpoints', () {
    test('smallCompact (<360dp) uses smallCompact config & scales down cleanly',
        () {
      final AppScreenData small = AppScreenData.fromMediaQuery(
        const MediaQueryData(size: Size(320, 568)),
      );
      expect(small.sizeClass, AppScreenSizeClass.smallCompact);
      expect(small.config, AppScreenConfig.smallCompact);
      expect(small.isSmallCompact, isTrue);
      expect(small.isCompact, isTrue);
      expect(small.scaleWidth, AppScreenConfig.smallCompact.minWidthScale);
      expect(small.scaleText, AppScreenConfig.smallCompact.minTextScale);
      expect(small.sp(14), lessThan(14));
      expect(small.navigationRailWidth, 0);
    });

    test('compact (360-599dp) returns 1.0x at 390x844 baseline', () {
      final AppScreenData baseline = AppScreenData.fromMediaQuery(
        const MediaQueryData(size: Size(390, 844)),
      );
      expect(baseline.sizeClass, AppScreenSizeClass.compact);
      expect(baseline.config, AppScreenConfig.compact);
      expect(baseline.scaleWidth, closeTo(1.0, 0.001));
      expect(baseline.scaleHeight, closeTo(1.0, 0.001));
      expect(baseline.scaleText, closeTo(1.0, 0.001));
      expect(baseline.w(16), closeTo(16.0, 0.01));
      expect(baseline.sp(14), closeTo(14.0, 0.01));

      final AppScreenData phone360 = AppScreenData.fromMediaQuery(
        const MediaQueryData(size: Size(360, 640)),
      );
      expect(phone360.sizeClass, AppScreenSizeClass.compact);
      expect(phone360.scaleWidth, closeTo(360 / 390, 0.001));
    });

    test('medium (600-839dp) uses 720x1024 baseline & medium layout tokens', () {
      final AppScreenData medium = AppScreenData.fromMediaQuery(
        const MediaQueryData(size: Size(720, 1024)),
      );
      expect(medium.sizeClass, AppScreenSizeClass.medium);
      expect(medium.config, AppScreenConfig.medium);
      expect(medium.isMedium, isTrue);
      expect(medium.scaleWidth, closeTo(1.0, 0.001));
      expect(medium.scaleHeight, closeTo(1.0, 0.001));
      expect(medium.scaleText, closeTo(1.0, 0.001));
      expect(medium.navigationRailWidth, closeTo(80, 0.1));
      expect(medium.contentMaxWidth, closeTo(720, 0.1));
      expect(medium.dialogMaxWidth, closeTo(500, 0.1));
    });

    test('expanded (>=840dp) uses 1024x768 baseline & clamps large tablets', () {
      final AppScreenData tablet10 = AppScreenData.fromMediaQuery(
        const MediaQueryData(size: Size(1024, 768)),
      );
      expect(tablet10.sizeClass, AppScreenSizeClass.expanded);
      expect(tablet10.config, AppScreenConfig.expanded);
      expect(tablet10.isExpanded, isTrue);
      expect(tablet10.scaleWidth, closeTo(1.0, 0.001));
      expect(tablet10.scaleHeight, closeTo(1.0, 0.001));
      expect(tablet10.scaleText, closeTo(1.0, 0.001));
      expect(tablet10.splitMasterWidth, closeTo(360, 0.1));
      expect(tablet10.navigationRailWidth, closeTo(86, 0.1));

      final AppScreenData tablet13 = AppScreenData.fromMediaQuery(
        const MediaQueryData(size: Size(1366, 1024)),
      );
      expect(tablet13.scaleWidth, AppScreenConfig.expanded.maxWidthScale);
      expect(tablet13.scaleText, AppScreenConfig.expanded.maxTextScale);

      // responsiveValue selects exact per-breakpoint value
      expect(
        tablet10.responsiveValue<int>(
          smallCompact: 1,
          compact: 2,
          medium: 3,
          expanded: 4,
        ),
        4,
      );
    });
  });

  group('AppScreenScope & multi-breakpoint Cashier overflow protection', () {
    testWidgets(
      'preserves accessibility scale (1.15x) and clamps extreme OEM scale per breakpoint',
      (WidgetTester tester) async {
        late double observedNormal;
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 640),
              textScaler: TextScaler.linear(1.15),
            ),
            child: AppScreenScope(
              child: Builder(
                builder: (BuildContext context) {
                  observedNormal = context.screen.textScaleFactor;
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        );
        expect(observedNormal, closeTo(1.15, 0.01));

        for (final ({Size size, double expectedMax}) tc in const <({
          Size size,
          double expectedMax,
        })>[
          (size: Size(340, 640), expectedMax: 1.18),
          (size: Size(390, 844), expectedMax: 1.25),
          (size: Size(720, 1024), expectedMax: 1.30),
          (size: Size(1024, 768), expectedMax: 1.35),
        ]) {
          late double observed;
          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(
                size: tc.size,
                textScaler: const TextScaler.linear(1.8),
              ),
              child: AppScreenScope(
                child: Builder(
                  builder: (BuildContext context) {
                    observed = context.screen.textScaleFactor;
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
          );
          expect(observed, closeTo(tc.expectedMax, 0.01), reason: '${tc.size}');
        }
      },
    );

    testWidgets(
      'CashierPage renders with zero overflow across smallCompact, compact, medium & expanded at 1.8x OEM font scale',
      (WidgetTester tester) async {
        final _MockCatalogBloc catalogBloc = _MockCatalogBloc();
        final _MockCartBloc cartBloc = _MockCartBloc();
        final _MockCheckoutBloc checkoutBloc = _MockCheckoutBloc();
        final _MockCategoriesBloc categoriesBloc = _MockCategoriesBloc();
        final _MockDebtRepository debtRepo = _MockDebtRepository();
        final _MockSettingsRepository settingsRepo = _MockSettingsRepository();

        when(() => settingsRepo.getSettings())
            .thenAnswer((_) async => const AppSettingsData());
        when(() => debtRepo.watchCustomers())
            .thenAnswer((_) => const Stream.empty());

        whenListen(
          categoriesBloc,
          const Stream<CategoriesState>.empty(),
          initialState: const CategoriesState(
            isLoading: false,
            categories: <Category>[
              Category(id: 1, name: 'minuman kemasan dingin & kopi'),
              Category(id: 2, name: 'sembako grosir'),
            ],
          ),
        );
        whenListen(
          catalogBloc,
          const Stream<CatalogState>.empty(),
          initialState: const CatalogState(
            isLoading: false,
            activeCategoryId: 1,
            products: <Product>[
              Product(
                id: 1,
                name: 'Beras Premium Pandan Wangi Kemasan 50kg Super',
                categoryId: 2,
                price: 12500000,
                wholesalePrice: 11800000,
                stock: 125,
                lowStockThreshold: 10,
                trackStock: true,
              ),
              Product(
                id: 2,
                name: 'Minyak Goreng Kemasan Refill 2 Liter',
                categoryId: 2,
                price: 38500,
                wholesalePrice: 36000,
                stock: 0,
                lowStockThreshold: 5,
                trackStock: true,
              ),
            ],
          ),
        );
        whenListen(
          cartBloc,
          const Stream<CartState>.empty(),
          initialState: const CartState(
            isWholesale: true,
            items: <CartItem>[
              CartItem(
                cartItemId: '1_11800000',
                productId: '1',
                name: 'Beras Premium Pandan Wangi Kemasan 50kg Super',
                price: 11800000,
                qty: 2,
                maxStock: 125,
              ),
            ],
          ),
        );
        whenListen(
          checkoutBloc,
          const Stream<CheckoutState>.empty(),
          initialState: const CheckoutState(),
        );

        for (final Size viewport in const <Size>[
          Size(320, 568), // smallCompact
          Size(340, 680), // smallCompact
          Size(360, 640), // compact
          Size(720, 1024), // medium (foldable / 8" tablet)
          Size(840, 520), // expanded (short landscape tablet)
          Size(1024, 768), // expanded (10" POS tablet)
          Size(1280, 800), // expanded (large POS tablet)
        ]) {
          tester.view.physicalSize = viewport;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(
                size: viewport,
                textScaler: const TextScaler.linear(1.8),
              ),
              child: MaterialApp(
                theme: AppTheme.light(),
                locale: const Locale('id'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                builder: (_, Widget? child) => AppScreenScope(child: child!),
                home: MultiBlocProvider(
                  providers: <BlocProvider<dynamic>>[
                    BlocProvider<CategoriesBloc>.value(value: categoriesBloc),
                    BlocProvider<CatalogBloc>.value(value: catalogBloc),
                    BlocProvider<CartBloc>.value(value: cartBloc),
                    BlocProvider<CheckoutBloc>.value(value: checkoutBloc),
                  ],
                  child: CashierPage(
                    debtRepository: debtRepo,
                    settingsRepository: settingsRepo,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'Overflow on $viewport',
          );
        }
      },
    );
  });
}
