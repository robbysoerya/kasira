import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pos_app_mobile/core/theme/app_theme.dart';
import 'package:pos_app_mobile/features/categories/domain/entities/category.dart';
import 'package:pos_app_mobile/features/categories/presentation/bloc/categories_bloc.dart';
import 'package:pos_app_mobile/features/categories/presentation/pages/categories_page.dart';
import 'package:pos_app_mobile/features/lan_sync/domain/entities/lan_sync_models.dart';
import 'package:pos_app_mobile/features/lan_sync/domain/repositories/lan_sync_repository.dart';
import 'package:pos_app_mobile/features/lan_sync/presentation/bloc/lan_sync_bloc.dart';
import 'package:pos_app_mobile/features/lan_sync/presentation/widgets/lan_sync_settings_sheet.dart';
import 'package:pos_app_mobile/features/lan_sync/presentation/widgets/lan_sync_status_widgets.dart';
import 'package:pos_app_mobile/features/printer/domain/entities/printer_device.dart';
import 'package:pos_app_mobile/features/products/domain/entities/product.dart';
import 'package:pos_app_mobile/features/products/presentation/bloc/products_bloc.dart';
import 'package:pos_app_mobile/features/products/presentation/pages/products_page.dart';
import 'package:pos_app_mobile/l10n/generated/app_localizations.dart';
import 'package:qr_flutter/qr_flutter.dart';

class _MockLanSyncBloc extends MockBloc<LanSyncEvent, LanSyncState>
    implements LanSyncBloc {}

class _MockProductsBloc extends MockBloc<ProductsEvent, ProductsState>
    implements ProductsBloc {}

class _MockCategoriesBloc extends MockBloc<CategoriesEvent, CategoriesState>
    implements CategoriesBloc {}

Widget _wrapApp(Widget child) {
  return MaterialApp(
    theme: AppTheme.light(),
    locale: const Locale('id'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
    registerFallbackValue(const LanSyncManualSyncRequested());
  });

  final DateTime now = DateTime(2026, 12, 17, 10, 30);

  const PairingPayload sampleQr = PairingPayload(
    storeId: 'store-1',
    hostId: 'host-1',
    hostName: 'Kasir Utama',
    ip: '192.168.1.10',
    port: 8765,
    token: '123456',
    storeKeyBase64: 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=',
  );

  final LanSyncRuntimeSnapshot hostSnapshot = LanSyncRuntimeSnapshot(
    config: const LanSyncConfig(
      role: LanSyncRole.host,
      deviceId: 'host-1',
      deviceName: 'Kasir Utama',
      storeId: 'store-1',
      hostId: 'host-1',
      hostName: 'Kasir Utama',
      hostIp: '192.168.1.10',
      hostPort: 8765,
    ),
    status: LanSyncConnectionStatus.hosting,
    pairingPayload: sampleQr,
    connectedPeerCount: 1,
    peers: <SyncPeerInfo>[
      SyncPeerInfo(
        deviceId: 'client-1',
        deviceName: 'Kasir Depan',
        pairedAt: now,
        lastSeenAt: now,
      ),
    ],
  );

  final LanSyncRuntimeSnapshot clientSnapshot = LanSyncRuntimeSnapshot(
    config: const LanSyncConfig(
      role: LanSyncRole.client,
      deviceId: 'client-1',
      deviceName: 'Kasir Depan',
      storeId: 'store-1',
      hostId: 'host-1',
      hostName: 'Kasir Utama',
      hostIp: '192.168.1.10',
      hostPort: 8765,
    ),
    status: LanSyncConnectionStatus.connected,
    hostPrinterStatus: const HostPrinterStatus(
      isConnected: true,
      printerName: 'RPP02N',
      paperWidth: PrinterPaperWidth.mm58,
    ),
    lastSyncedAt: now,
  );

  group('LanSyncSettingsSheet & LanSyncStatusBanner', () {
    testWidgets('renders Host QR code, LAN address, and paired device list',
        (WidgetTester tester) async {
      final _MockLanSyncBloc lanBloc = _MockLanSyncBloc();
      whenListen(
        lanBloc,
        const Stream<LanSyncState>.empty(),
        initialState: LanSyncState(snapshot: hostSnapshot),
      );

      await tester.pumpWidget(
        _wrapApp(
          BlocProvider<LanSyncBloc>.value(
            value: lanBloc,
            child: const Scaffold(body: LanSyncSettingsSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.text('192.168.1.10:8765'), findsOneWidget);
      expect(find.text('Kasir Depan'), findsOneWidget);
    });

    testWidgets('renders Client connected state with Host printer bridge & Sync Now',
        (WidgetTester tester) async {
      final _MockLanSyncBloc lanBloc = _MockLanSyncBloc();
      whenListen(
        lanBloc,
        const Stream<LanSyncState>.empty(),
        initialState: LanSyncState(snapshot: clientSnapshot),
      );

      await tester.pumpWidget(
        _wrapApp(
          BlocProvider<LanSyncBloc>.value(
            value: lanBloc,
            child: const Scaffold(body: LanSyncSettingsSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('RPP02N'), findsOneWidget);
      final Finder syncNowBtn = find.text('Sinkronkan Sekarang');
      expect(syncNowBtn, findsOneWidget);
      await tester.ensureVisible(syncNowBtn);
      await tester.tap(syncNowBtn);
      await tester.pump();
      verify(() => lanBloc.add(const LanSyncManualSyncRequested())).called(1);
    });

    testWidgets('LanSyncStatusBanner hides in Standalone and renders in Client',
        (WidgetTester tester) async {
      final _MockLanSyncBloc standaloneBloc = _MockLanSyncBloc();
      whenListen(
        standaloneBloc,
        const Stream<LanSyncState>.empty(),
        initialState: const LanSyncState(),
      );

      await tester.pumpWidget(
        _wrapApp(
          BlocProvider<LanSyncBloc>.value(
            value: standaloneBloc,
            child: const Scaffold(body: LanSyncStatusBanner()),
          ),
        ),
      );
      expect(find.byType(InkWell), findsNothing);

      final _MockLanSyncBloc clientBloc = _MockLanSyncBloc();
      whenListen(
        clientBloc,
        const Stream<LanSyncState>.empty(),
        initialState: LanSyncState(snapshot: clientSnapshot),
      );

      await tester.pumpWidget(
        _wrapApp(
          BlocProvider<LanSyncBloc>.value(
            value: clientBloc,
            child: const Scaffold(body: LanSyncStatusBanner()),
          ),
        ),
      );
      expect(find.textContaining('Kasir Pembantu'), findsOneWidget);
    });
  });

  group('Mode Kasir Saja UI guards', () {
    testWidgets('ProductsPage hides write actions and shows read-only banner on Client',
        (WidgetTester tester) async {
      final _MockLanSyncBloc lanBloc = _MockLanSyncBloc();
      final _MockProductsBloc productsBloc = _MockProductsBloc();
      final _MockCategoriesBloc categoriesBloc = _MockCategoriesBloc();

      whenListen(
        lanBloc,
        const Stream<LanSyncState>.empty(),
        initialState: LanSyncState(snapshot: clientSnapshot),
      );
      whenListen(
        productsBloc,
        const Stream<ProductsState>.empty(),
        initialState: const ProductsState(
          isLoading: false,
          products: <Product>[
            Product(
              id: 1,
              name: 'Gula Pasir 1kg',
              price: 16000,
              wholesalePrice: 15000,
              stock: 20,
              lowStockThreshold: 5,
              trackStock: true,
            ),
          ],
        ),
      );
      whenListen(
        categoriesBloc,
        const Stream<CategoriesState>.empty(),
        initialState: const CategoriesState(
          isLoading: false,
          categories: <Category>[Category(id: 1, name: 'sembako')],
        ),
      );

      await tester.pumpWidget(
        _wrapApp(
          MultiBlocProvider(
            providers: <BlocProvider<dynamic>>[
              BlocProvider<LanSyncBloc>.value(value: lanBloc),
              BlocProvider<ProductsBloc>.value(value: productsBloc),
              BlocProvider<CategoriesBloc>.value(value: categoriesBloc),
            ],
            child: const ProductsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LanSyncReadOnlyBanner), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
    });

    testWidgets(
      'CategoriesPage (standalone & embedded) hides add/edit/delete on Client',
      (WidgetTester tester) async {
        final _MockLanSyncBloc lanBloc = _MockLanSyncBloc();
        final _MockCategoriesBloc categoriesBloc = _MockCategoriesBloc();

        whenListen(
          lanBloc,
          const Stream<LanSyncState>.empty(),
          initialState: LanSyncState(snapshot: clientSnapshot),
        );
        whenListen(
          categoriesBloc,
          const Stream<CategoriesState>.empty(),
          initialState: const CategoriesState(
            isLoading: false,
            categories: <Category>[Category(id: 1, name: 'minuman')],
          ),
        );

        await tester.pumpWidget(
          _wrapApp(
            MultiBlocProvider(
              providers: <BlocProvider<dynamic>>[
                BlocProvider<LanSyncBloc>.value(value: lanBloc),
                BlocProvider<CategoriesBloc>.value(value: categoriesBloc),
              ],
              child: const CategoriesPage(embedded: false),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(LanSyncReadOnlyBanner), findsOneWidget);
        expect(find.text('Tambah'), findsNothing);
        expect(find.byIcon(Icons.edit_outlined), findsNothing);
        expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
      },
    );
  });
}
