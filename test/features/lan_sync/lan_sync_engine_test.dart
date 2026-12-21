import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pos_app_mobile/core/database/app_database.dart';
import 'package:pos_app_mobile/core/error/result.dart';
import 'package:pos_app_mobile/core/security/secure_storage_service.dart';
import 'package:pos_app_mobile/features/cashier/data/repositories/cashier_repository_impl.dart';
import 'package:pos_app_mobile/features/cashier/domain/entities/cart_item.dart';
import 'package:pos_app_mobile/features/categories/data/repositories/category_repository_impl.dart';
import 'package:pos_app_mobile/features/categories/domain/entities/category.dart';
import 'package:pos_app_mobile/features/debts/data/repositories/debt_repository_impl.dart';
import 'package:pos_app_mobile/features/debts/domain/entities/customer.dart';
import 'package:pos_app_mobile/features/lan_sync/data/mappers/sync_op_applier.dart';
import 'package:pos_app_mobile/features/lan_sync/data/mappers/sync_snapshot_codec.dart';
import 'package:pos_app_mobile/features/lan_sync/data/repositories/lan_sync_repository_impl.dart';
import 'package:pos_app_mobile/features/lan_sync/data/services/hlc_clock.dart';
import 'package:pos_app_mobile/features/lan_sync/data/services/lan_discovery_service.dart';
import 'package:pos_app_mobile/features/lan_sync/data/services/lan_foreground_bridge.dart';
import 'package:pos_app_mobile/features/lan_sync/data/services/sync_crypto_service.dart';
import 'package:pos_app_mobile/features/lan_sync/domain/entities/lan_sync_models.dart';
import 'package:pos_app_mobile/features/printer/domain/entities/printer_device.dart';
import 'package:pos_app_mobile/features/printer/domain/repositories/printer_repository.dart';
import 'package:pos_app_mobile/features/printer/presentation/bloc/printer_bloc.dart';
import 'package:pos_app_mobile/features/products/data/repositories/product_repository_impl.dart';
import 'package:pos_app_mobile/features/products/domain/entities/product.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;

class _FakeSecureStorage implements SecureStorageService {
  final Map<String, String> _store = <String, String>{};

  @override
  Future<void> deleteKey(String key) async {
    _store.remove(key);
  }

  @override
  Future<String> getOrCreateDatabaseKey() async {
    return _store.putIfAbsent('db_key', () => 'test-db-key');
  }

  @override
  Future<String?> readString(String key) async => _store[key];

  @override
  Future<void> writeString(String key, String value) async {
    _store[key] = value;
  }
}

class _FakeDiscoveryService implements LanDiscoveryService {
  @override
  Stream<DiscoveredLanHost> discoverHosts({required String storeId}) =>
      const Stream<DiscoveredLanHost>.empty();

  @override
  Future<String?> getLocalWifiIpv4() async => '127.0.0.1';

  @override
  Future<void> startBroadcast({
    required String storeId,
    required String hostId,
    required String hostName,
    required int port,
  }) async {}

  @override
  Future<void> stopBroadcast() async {}

  @override
  Future<void> stopDiscovery() async {}
}

class _FakeForegroundBridge implements LanForegroundBridge {
  int startCount = 0;
  int stopCount = 0;

  @override
  Future<void> openBatteryOptimizationSettings() async {}

  @override
  Future<void> startHostForeground({
    required String title,
    required String subtitle,
  }) async {
    startCount++;
  }

  @override
  Future<void> stopHostForeground() async {
    stopCount++;
  }

  @override
  Future<void> updateHostNotification({
    required String title,
    required String subtitle,
  }) async {}
}

class _MockPrinterRepository extends Mock implements PrinterRepository {}

class _FakeReceiptData extends Fake implements ReceiptData {}

class _FakeStoreProfile extends Fake implements StoreProfile {}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    registerFallbackValue(_FakeReceiptData());
    registerFallbackValue(_FakeStoreProfile());
  });

  group('HlcClock, SyncCryptoService & PairingPayload', () {
    test('HlcClock preserves strict lexicographical causal order', () {
      DateTime fakeNow = DateTime.fromMillisecondsSinceEpoch(1700000000000);
      final HlcClock clockA = HlcClock(
        deviceId: 'devA',
        nowProvider: () => fakeNow,
      );
      final HlcClock clockB = HlcClock(
        deviceId: 'devB',
        nowProvider: () => fakeNow.subtract(const Duration(seconds: 5)),
      );

      final String t1 = clockA.tick();
      final String t2 = clockA.tick();
      expect(t2.compareTo(t1), greaterThan(0));

      // Device B receives t2 from future-ahead A and advances causally past t2
      final String t3 = clockB.receive(t2);
      expect(t3.compareTo(t2), greaterThan(0));

      fakeNow = fakeNow.add(const Duration(seconds: 1));
      final String t4 = clockA.tick();
      expect(t4.compareTo(t3), greaterThan(0));
    });

    test(
      'SyncCryptoService round-trips AES-256-GCM plain & gzip and rejects tampering',
      () async {
        final String key = SyncCryptoService.generateStoreKeyBase64();
        final Map<String, dynamic> original = <String, dynamic>{
          'storeId': 'store-1',
          'ops': <Map<String, dynamic>>[
            <String, dynamic>{'id': 1, 'name': 'Beras 5kg', 'price': 72000},
          ],
        };

        final String plainEnv = await SyncCryptoService.encryptJson(
          original,
          keyBase64: key,
          aad: 'POST:/v1/sync/push',
        );
        final Map<String, dynamic> decodedPlain =
            await SyncCryptoService.decryptJson(
          plainEnv,
          keyBase64: key,
          aad: 'POST:/v1/sync/push',
        );
        expect(decodedPlain, equals(original));

        final String gzEnv = await SyncCryptoService.encryptJson(
          original,
          keyBase64: key,
          aad: 'GET:/v1/sync/bootstrap',
          compress: true,
        );
        final Map<String, dynamic> decodedGz =
            await SyncCryptoService.decryptJson(
          gzEnv,
          keyBase64: key,
          aad: 'GET:/v1/sync/bootstrap',
        );
        expect(decodedGz, equals(original));

        // Wrong AAD must fail authentication
        await expectLater(
          () => SyncCryptoService.decryptJson(
            plainEnv,
            keyBase64: key,
            aad: 'POST:/v1/wrong',
          ),
          throwsA(isA<Object>()),
        );

        // Wrong key must fail authentication
        final String otherKey = SyncCryptoService.generateStoreKeyBase64();
        await expectLater(
          () => SyncCryptoService.decryptJson(
            plainEnv,
            keyBase64: otherKey,
            aad: 'POST:/v1/sync/push',
          ),
          throwsA(isA<Object>()),
        );
      },
    );

    test('PairingPayload QR round-trips and rejects invalid strings', () {
      const PairingPayload payload = PairingPayload(
        storeId: 'store-xyz',
        hostId: 'host-1',
        hostName: 'Kasir Depan',
        ip: '192.168.1.55',
        port: 8765,
        token: '654321',
        storeKeyBase64: 'secret-key-b64',
      );

      final String encoded = payload.encodeQr();
      final PairingPayload? decoded = PairingPayload.tryDecodeQr(encoded);
      expect(decoded, equals(payload));
      expect(PairingPayload.tryDecodeQr('https://example.com'), isNull);
      expect(PairingPayload.tryDecodeQr('POSLAN1:{bad-json'), isNull);
    });
  });

  group('Database v1 -> v2 schema migration', () {
    test(
      'preserves all v1 business rows and backfills unique UUIDv7 sync_ids',
      () async {
        final sqlite3.Database raw = sqlite3.sqlite3.openInMemory();
        raw.execute('''
          CREATE TABLE categories (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE
          );
          CREATE TABLE products (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            category_id INTEGER REFERENCES categories(id),
            price INTEGER NOT NULL,
            wholesale_price INTEGER NOT NULL DEFAULT 0,
            stock INTEGER NOT NULL DEFAULT 0,
            low_stock_threshold INTEGER NOT NULL DEFAULT 5,
            barcode TEXT,
            track_stock INTEGER NOT NULL DEFAULT 1
          );
          CREATE TABLE transactions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            created_at TEXT NOT NULL,
            total INTEGER NOT NULL,
            payment INTEGER NOT NULL,
            change INTEGER NOT NULL,
            item_count INTEGER NOT NULL,
            payment_type TEXT NOT NULL DEFAULT 'cash'
          );
          CREATE TABLE transaction_items (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            transaction_id INTEGER NOT NULL REFERENCES transactions(id),
            product_id TEXT NOT NULL,
            name TEXT NOT NULL,
            price INTEGER NOT NULL,
            qty INTEGER NOT NULL
          );
          CREATE TABLE stock_movements (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            product_id INTEGER NOT NULL REFERENCES products(id),
            delta INTEGER NOT NULL,
            reason TEXT NOT NULL,
            created_at TEXT NOT NULL,
            transaction_id INTEGER
          );
          CREATE TABLE customers (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            phone TEXT NOT NULL DEFAULT ''
          );
          CREATE TABLE debts (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            customer_id INTEGER NOT NULL REFERENCES customers(id),
            transaction_id INTEGER NOT NULL REFERENCES transactions(id),
            amount INTEGER NOT NULL,
            paid_amount INTEGER NOT NULL DEFAULT 0,
            status TEXT NOT NULL DEFAULT 'unpaid',
            created_at TEXT NOT NULL
          );
          CREATE TABLE debt_payments (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            debt_id INTEGER NOT NULL REFERENCES debts(id),
            amount INTEGER NOT NULL,
            note TEXT NOT NULL DEFAULT '',
            created_at TEXT NOT NULL
          );
          CREATE TABLE settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          );
          CREATE TABLE held_carts (
            id TEXT PRIMARY KEY,
            note TEXT NOT NULL DEFAULT '',
            is_wholesale INTEGER NOT NULL DEFAULT 0,
            items_json TEXT NOT NULL,
            created_at TEXT NOT NULL
          );
          INSERT INTO categories (id, name) VALUES (1, 'minuman');
          INSERT INTO products (id, name, category_id, price, stock)
            VALUES (1, 'Teh Botol', 1, 5000, 20);
          INSERT INTO customers (id, name, phone)
            VALUES (1, 'Bu Sari', '081234');
          INSERT INTO transactions (id, created_at, total, payment, change, item_count, payment_type)
            VALUES (1, '2026-01-01T10:00:00Z', 10000, 10000, 0, 2, 'cash');
          INSERT INTO transaction_items (id, transaction_id, product_id, name, price, qty)
            VALUES (1, 1, '1', 'Teh Botol', 5000, 2);
          INSERT INTO stock_movements (id, product_id, delta, reason, created_at, transaction_id)
            VALUES (1, 1, -2, 'sale', '2026-01-01T10:00:00Z', 1);
          INSERT INTO debts (id, customer_id, transaction_id, amount, paid_amount, status, created_at)
            VALUES (1, 1, 1, 10000, 5000, 'partial', '2026-01-01T10:00:00Z');
          INSERT INTO debt_payments (id, debt_id, amount, note, created_at)
            VALUES (1, 1, 5000, 'DP', '2026-01-01T10:00:00Z');
          PRAGMA user_version = 1;
        ''');

        final AppDatabase db = AppDatabase(NativeDatabase.opened(raw));
        addTearDown(db.close);

        final List<CategoryRow> cats = await db.select(db.categories).get();
        final List<ProductRow> prods = await db.select(db.products).get();
        final List<CustomerRow> custs = await db.select(db.customers).get();
        final List<TransactionRow> txns =
            await db.select(db.transactions).get();
        final List<DebtRow> debts = await db.select(db.debts).get();
        final List<DebtPaymentRow> pays =
            await db.select(db.debtPayments).get();
        final List<StockMovementRow> moves =
            await db.select(db.stockMovements).get();

        expect(cats, hasLength(1));
        expect(prods, hasLength(1));
        expect(custs, hasLength(1));
        expect(txns, hasLength(1));
        expect(debts, hasLength(1));
        expect(pays, hasLength(1));
        expect(moves, hasLength(1));

        final Set<String> syncIds = <String>{
          cats.first.syncId,
          prods.first.syncId,
          custs.first.syncId,
          txns.first.syncId,
          debts.first.syncId,
          pays.first.syncId,
          moves.first.syncId,
        };
        expect(syncIds.every((String id) => id.length >= 32), isTrue);
        expect(syncIds, hasLength(7));

        // Verify new sync tables are queryable
        expect(await db.select(db.syncOutbox).get(), isEmpty);
        expect(await db.select(db.syncJournal).get(), isEmpty);
        expect(await db.select(db.syncPeers).get(), isEmpty);
      },
    );
  });

  group('SyncOpApplier conflict resolution & Mode Kasir Saja enforcement', () {
    late AppDatabase hostDb;
    late SyncOpApplier hostApplier;
    late ProductRepositoryImpl hostProducts;

    setUp(() {
      hostDb = AppDatabase.inMemory()
        ..configureSyncContext(role: LanSyncRole.host, deviceId: 'host-1');
      hostApplier = SyncOpApplier(hostDb);
      hostProducts = ProductRepositoryImpl(hostDb);
    });

    tearDown(() async {
      await hostDb.close();
    });

    test('rejects Host-only ops from Client with forbidden status', () async {
      final List<SyncOpType> forbiddenOps = <SyncOpType>[
        SyncOpType.categoryUpsert,
        SyncOpType.categoryDelete,
        SyncOpType.productUpsert,
        SyncOpType.productDelete,
        SyncOpType.stockDelta,
        SyncOpType.voidTxn,
        SyncOpType.customerDelete,
      ];

      for (final SyncOpType opType in forbiddenOps) {
        final ({ClientOpApplyStatus status, int? seq}) res =
            await hostApplier.applyAndJournalFromClient(
          SyncOp(
            opId: SyncIdGenerator.newId(),
            opType: opType,
            entitySyncId: SyncIdGenerator.newId(),
            originDeviceId: 'client-1',
            hlc: hostDb.nextHlc(),
            payload: const <String, dynamic>{},
          ),
        );
        expect(res.status, ClientOpApplyStatus.forbidden, reason: opType.name);
        expect(res.seq, isNull);
      }

      // Journal must remain untouched
      expect(await hostDb.select(hostDb.syncJournal).get(), isEmpty);
    });

    test(
      'commutes concurrent offline sales into exact stock and deduplicates opId',
      () async {
        final Product p = (await hostProducts.addProduct(
          const ProductInput(
            name: 'Indomie Goreng',
            price: 3500,
            wholesalePrice: 3200,
            stock: 10,
            lowStockThreshold: 2,
            trackStock: true,
          ),
        ))
            .dataOrNull!;
        final ProductRow pRow = await (hostDb.select(hostDb.products)
              ..where(($ProductsTable t) => t.id.equals(p.id)))
            .getSingle();

        // Host sells 2 locally -> stock 8
        final CashierRepositoryImpl hostCashier = CashierRepositoryImpl(hostDb);
        await hostCashier.createCashCheckout(
          total: 7000,
          payment: 10000,
          change: 3000,
          items: <CartItem>[
            CartItem(
              cartItemId: '${p.id}_3500',
              productId: '${p.id}',
              name: p.name,
              price: 3500,
              qty: 2,
              maxStock: 10,
            ),
          ],
        );

        // Client sold 3 offline before syncing -> pushed as saleBundle
        final SyncOp clientSale = SyncOp(
          opId: SyncIdGenerator.newId(),
          opType: SyncOpType.saleBundle,
          entitySyncId: SyncIdGenerator.newId(),
          originDeviceId: 'client-1',
          hlc: hostDb.nextHlc(),
          payload: <String, dynamic>{
            'transaction': <String, dynamic>{
              'syncId': SyncIdGenerator.newId(),
              'createdAt': DateTime.now().toUtc().toIso8601String(),
              'total': 10500,
              'payment': 20000,
              'change': 9500,
              'itemCount': 3,
              'paymentType': 'cash',
            },
            'items': <Map<String, dynamic>>[
              <String, dynamic>{
                'syncId': SyncIdGenerator.newId(),
                'productSyncId': pRow.syncId,
                'name': p.name,
                'price': 3500,
                'qty': 3,
              },
            ],
            'stockMovements': <Map<String, dynamic>>[
              <String, dynamic>{
                'syncId': SyncIdGenerator.newId(),
                'productSyncId': pRow.syncId,
                'delta': -3,
                'reason': 'sale',
                'createdAt': DateTime.now().toUtc().toIso8601String(),
              },
            ],
          },
        );

        final ({ClientOpApplyStatus status, int? seq}) firstApply =
            await hostApplier.applyAndJournalFromClient(clientSale);
        expect(firstApply.status, ClientOpApplyStatus.applied);
        expect((await hostProducts.getById(p.id))!.stock, 5); // 10 - 2 - 3 = 5

        // Retrying exact same opId is idempotent (must NOT deduct stock twice!)
        final ({ClientOpApplyStatus status, int? seq}) duplicateApply =
            await hostApplier.applyAndJournalFromClient(clientSale);
        expect(duplicateApply.status, ClientOpApplyStatus.duplicate);
        expect(duplicateApply.seq, firstApply.seq);
        expect((await hostProducts.getById(p.id))!.stock, 5);
      },
    );
  });

  group('End-to-end Loopback Multi-Cashier LAN Sync + Print Bridge', () {
    late AppDatabase hostDb;
    late AppDatabase clientDb;
    late _MockPrinterRepository hostPrinterRepo;
    late _MockPrinterRepository clientPrinterRepo;
    late LanSyncRepositoryImpl hostSync;
    late LanSyncRepositoryImpl clientSync;
    late _FakeForegroundBridge hostFg;

    setUp(() {
      hostDb = AppDatabase.inMemory();
      clientDb = AppDatabase.inMemory();
      hostPrinterRepo = _MockPrinterRepository();
      clientPrinterRepo = _MockPrinterRepository();
      hostFg = _FakeForegroundBridge();

      when(() => hostPrinterRepo.watchConnectionStatus())
          .thenAnswer((_) => const Stream<bool>.empty());
      when(() => clientPrinterRepo.watchConnectionStatus())
          .thenAnswer((_) => const Stream<bool>.empty());
      when(
        () => hostPrinterRepo.printTransactionReceipt(
          receipt: any(named: 'receipt'),
          store: any(named: 'store'),
        ),
      ).thenAnswer((_) async => const Success<void>(null));

      hostSync = LanSyncRepositoryImpl(
        db: hostDb,
        secureStorage: _FakeSecureStorage(),
        printerRepository: hostPrinterRepo,
        discoveryService: _FakeDiscoveryService(),
        foregroundBridge: hostFg,
        enableWakelock: false,
      );

      clientSync = LanSyncRepositoryImpl(
        db: clientDb,
        secureStorage: _FakeSecureStorage(),
        printerRepository: clientPrinterRepo,
        discoveryService: _FakeDiscoveryService(),
        foregroundBridge: _FakeForegroundBridge(),
        enableWakelock: false,
      );
    });

    tearDown(() async {
      await clientSync.dispose();
      await hostSync.dispose();
      await clientDb.close();
      await hostDb.close();
    });

    test(
      'full lifecycle: QR pairing -> bootstrap -> offline debt sale & payment -> Host void -> BT print bridge -> revoke',
      () async {
        final CategoryRepositoryImpl hostCats = CategoryRepositoryImpl(hostDb);
        final ProductRepositoryImpl hostProds = ProductRepositoryImpl(hostDb);
        final CashierRepositoryImpl hostCashier = CashierRepositoryImpl(hostDb);
        final DebtRepositoryImpl hostDebts = DebtRepositoryImpl(hostDb);

        final CategoryRepositoryImpl clientCats =
            CategoryRepositoryImpl(clientDb);
        final ProductRepositoryImpl clientProds =
            ProductRepositoryImpl(clientDb);
        final CashierRepositoryImpl clientCashier =
            CashierRepositoryImpl(clientDb);
        final DebtRepositoryImpl clientDebts = DebtRepositoryImpl(clientDb);

        // 1. Host prepares catalog & starts Host on loopback ephemeral port
        final int catId = (await hostCats.addCategory('Sembako')).dataOrNull!;
        final Product beras = (await hostProds.addProduct(
          ProductInput(
            name: 'Beras 5kg',
            categoryId: catId,
            price: 75000,
            wholesalePrice: 70000,
            stock: 10,
            lowStockThreshold: 2,
            trackStock: true,
          ),
        ))
            .dataOrNull!;

        await hostSync.initialize();
        await clientSync.initialize();

        final Result<PairingPayload> hostStart = await hostSync.startHost(
          hostName: 'Kasir Utama',
          preferredPort: 0,
          bindAddress: InternetAddress.loopbackIPv4,
        );
        expect(hostStart.isSuccess, isTrue);
        expect(hostFg.startCount, 1);

        // Mark Host Bluetooth printer as connected
        hostSync.updateHostPrinterStatus(
          const HostPrinterStatus(
            isConnected: true,
            printerName: 'RPP02N Thermal',
            paperWidth: PrinterPaperWidth.mm58,
          ),
        );

        final String qrString = hostStart.dataOrNull!.encodeQr();

        // 2. Client pairs via QR -> installs encrypted bootstrap snapshot
        final Result<void> pairRes = await clientSync.pairWithQr(
          qrString,
          deviceName: 'Kasir 2',
        );
        expect(
          pairRes.isSuccess,
          isTrue,
          reason: pairRes.failureOrNull?.message,
        );
        expect(clientSync.currentSnapshot.role, LanSyncRole.client);
        expect(clientSync.currentSnapshot.isClientReadOnly, isTrue);

        final List<Category> clientCatList = await clientCats.getAll();
        final List<Product> clientProdList = await clientProds.getAllProducts();
        expect(clientCatList.map((Category c) => c.name), contains('sembako'));
        expect(clientProdList, hasLength(1));
        expect(clientProdList.first.name, 'Beras 5kg');
        expect(clientProdList.first.stock, 10);

        // 3. Client creates a new customer + offline debt checkout (2x Beras = 150k, DP 50k) + installment 30k
        final Customer clientCustomer = (await clientDebts.addCustomer(
          name: 'Warung Pak Joko',
          phone: '0811223344',
        ))
            .dataOrNull!;

        final Result<ReceiptData> debtSale =
            await clientCashier.createDebtCheckout(
          total: 150000,
          downPayment: 50000,
          customer: clientCustomer,
          items: <CartItem>[
            CartItem(
              cartItemId: '${clientProdList.first.id}_75000',
              productId: '${clientProdList.first.id}',
              name: 'Beras 5kg',
              price: 75000,
              qty: 2,
              maxStock: 10,
            ),
          ],
        );
        expect(debtSale.isSuccess, isTrue);

        final List<Debt> clientDebtList = await clientDebts
            .watchCustomerDebtsWithPayments(clientCustomer.id)
            .first;
        expect(clientDebtList, hasLength(1));
        final Result<void> payRes = await clientDebts.recordSinglePayment(
          debt: clientDebtList.first,
          amount: 30000,
          note: 'Cicilan 1',
        );
        expect(payRes.isSuccess, isTrue);

        // Sync Client -> Host
        final Result<void> sync1 = await clientSync.syncNow();
        expect(sync1.isSuccess, isTrue, reason: sync1.failureOrNull?.message);
        expect(clientSync.currentSnapshot.pendingOutboxCount, 0);

        // Verify Host received stock deduction (10 - 2 = 8), transaction, customer, debt (paid = 50k + 30k = 80k)
        final Product hostBerasAfterSale = (await hostProds.getById(beras.id))!;
        expect(hostBerasAfterSale.stock, 8);

        final List<Customer> hostCustomers =
            await hostDebts.watchCustomers().first;
        expect(
          hostCustomers.map((Customer c) => c.name),
          contains('Warung Pak Joko'),
        );
        final List<Debt> hostDebtRows = await hostDebts
            .watchCustomerDebtsWithPayments(hostCustomers.first.id)
            .first;
        expect(hostDebtRows, hasLength(1));
        expect(hostDebtRows.first.amount, 150000);
        expect(hostDebtRows.first.paidAmount, 80000);
        expect(hostDebtRows.first.status, DebtStatus.partial);

        // 4. Host adds a new product AND voids the synced transaction -> Client pulls both
        await hostProds.addProduct(
          ProductInput(
            name: 'Kopi Tubruk',
            categoryId: catId,
            price: 12000,
            wholesalePrice: 10000,
            stock: 25,
            lowStockThreshold: 5,
            trackStock: true,
          ),
        );
        final List<TransactionRow> hostTxns =
            await hostDb.select(hostDb.transactions).get();
        expect(hostTxns, hasLength(1));

        final Result<void> voidRes =
            await hostCashier.voidTransaction(hostTxns.first.id);
        expect(voidRes.isSuccess, isTrue);
        expect((await hostProds.getById(beras.id))!.stock, 10);

        final Result<void> sync2 = await clientSync.syncNow();
        expect(sync2.isSuccess, isTrue);

        final List<Product> clientProdsAfterPull =
            await clientProds.getAllProducts();
        expect(
          clientProdsAfterPull.map((Product p) => p.name),
          containsAll(<String>['Beras 5kg', 'Kopi Tubruk']),
        );
        final Product clientBerasRestored = clientProdsAfterPull
            .firstWhere((Product p) => p.name == 'Beras 5kg');
        expect(clientBerasRestored.stock, 10);

        final List<TransactionRow> clientTxnsAfterVoid =
            await clientDb.select(clientDb.transactions).get();
        expect(clientTxnsAfterVoid, isEmpty);

        // 5. Bluetooth Print Bridge relay: Client PrinterBloc (no local BT) -> Host Bluetooth Printer
        expect(clientSync.currentSnapshot.canPrintViaHost, isTrue);
        final PrinterBloc clientPrinterBloc = PrinterBloc(
          repository: clientPrinterRepo,
          lanSyncRepository: clientSync,
        );
        addTearDown(clientPrinterBloc.close);

        clientPrinterBloc.add(
          PrinterReceiptPrintRequested(
            receipt: debtSale.dataOrNull!,
            store: const StoreProfile(
              name: 'Toko Sumber Makmur',
              address: 'Jl. Merdeka 1',
              phone: '08123456789',
              receiptFooter: 'Terima kasih',
            ),
          ),
        );

        await expectLater(
          clientPrinterBloc.stream,
          emitsThrough(
            predicate<PrinterState>(
              (PrinterState s) =>
                  !s.isPrinting &&
                  s.feedbackType == PrinterFeedbackType.printed,
            ),
          ),
        );
        verify(
          () => hostPrinterRepo.printTransactionReceipt(
            receipt: any(named: 'receipt'),
            store: any(named: 'store'),
          ),
        ).called(1);

        // 6. Host revokes Client -> subsequent sync must fail with revoked error
        final String clientDeviceId =
            clientSync.currentSnapshot.config.deviceId;
        final Result<void> revokeRes =
            await hostSync.revokePeer(clientDeviceId);
        expect(revokeRes.isSuccess, isTrue);

        final Result<void> syncAfterRevoke = await clientSync.syncNow();
        expect(syncAfterRevoke.isFailure, isTrue);
      },
    );
  });

  group('Working-Set First Bootstrap & Chunked Batch Install', () {
    test(
      'excludes old paid transactions & stock_movements while preserving active debts, recent txns, and >500-row batches',
      () async {
        final AppDatabase hostDb = AppDatabase.inMemory();
        final AppDatabase clientDb = AppDatabase.inMemory();
        addTearDown(hostDb.close);
        addTearDown(clientDb.close);

        final DateTime now = DateTime.utc(2026, 12, 21, 10, 0);
        final String oldIso =
            now.subtract(const Duration(days: 60)).toIso8601String();
        final String recentIso =
            now.subtract(const Duration(days: 5)).toIso8601String();

        final int catId = await hostDb
            .into(hostDb.categories)
            .insert(CategoriesCompanion.insert(name: 'sembako'));

        // Seed 610 products (> 500 batch chunk boundary)
        await hostDb.batch((Batch b) {
          b.insertAll(
            hostDb.products,
            List<ProductsCompanion>.generate(
              610,
              (int i) => ProductsCompanion.insert(
                name: 'Item $i',
                categoryId: Value<int?>(catId),
                price: 10000 + i,
                wholesalePrice: 9000 + i,
                stock: const Value<int>(20),
                trackStock: const Value<bool>(true),
              ),
            ),
          );
        });
        final ProductRow firstProd =
            (await (hostDb.select(hostDb.products)..limit(1)).getSingle());

        // Seed a historical stock movement (should be skipped in Working-Set mode)
        await hostDb.into(hostDb.stockMovements).insert(
              StockMovementsCompanion.insert(
                productId: firstProd.id,
                delta: 20,
                reason: 'restock',
                createdAt: oldIso,
              ),
            );

        final int custId = await hostDb.into(hostDb.customers).insert(
              CustomersCompanion.insert(
                name: 'Pak Rudi',
                phone: const Value<String>('0812'),
              ),
            );

        // 1) Old PAID cash transaction (60 days ago) -> should be EXCLUDED
        final int oldCashTxnId = await hostDb.into(hostDb.transactions).insert(
              TransactionsCompanion.insert(
                createdAt: oldIso,
                total: 20000,
                payment: 20000,
                change: 0,
                itemCount: 2,
                paymentType: 'cash',
              ),
            );
        await hostDb.into(hostDb.transactionItems).insert(
              TransactionItemsCompanion.insert(
                transactionId: oldCashTxnId,
                productId: '${firstProd.id}',
                name: 'Old Cash Item',
                price: 10000,
                qty: 2,
              ),
            );

        // 2) Old UNPAID debt transaction (60 days ago) -> MUST BE INCLUDED
        final int oldDebtTxnId = await hostDb.into(hostDb.transactions).insert(
              TransactionsCompanion.insert(
                createdAt: oldIso,
                total: 50000,
                payment: 10000,
                change: 0,
                itemCount: 5,
                paymentType: 'debt',
              ),
            );
        await hostDb.into(hostDb.transactionItems).insert(
              TransactionItemsCompanion.insert(
                transactionId: oldDebtTxnId,
                productId: '${firstProd.id}',
                name: 'Old Unpaid Debt Item',
                price: 10000,
                qty: 5,
              ),
            );
        final int oldDebtId = await hostDb.into(hostDb.debts).insert(
              DebtsCompanion.insert(
                customerId: custId,
                transactionId: oldDebtTxnId,
                amount: 50000,
                paidAmount: const Value<int>(10000),
                status: 'partial',
                createdAt: oldIso,
              ),
            );
        await hostDb.into(hostDb.debtPayments).insert(
              DebtPaymentsCompanion.insert(
                debtId: oldDebtId,
                amount: 10000,
                note: const Value<String>('DP lama'),
                createdAt: oldIso,
              ),
            );

        // 3) Recent cash transaction (5 days ago) -> MUST BE INCLUDED
        final int recentTxnId = await hostDb.into(hostDb.transactions).insert(
              TransactionsCompanion.insert(
                createdAt: recentIso,
                total: 10000,
                payment: 10000,
                change: 0,
                itemCount: 1,
                paymentType: 'cash',
              ),
            );
        await hostDb.into(hostDb.transactionItems).insert(
              TransactionItemsCompanion.insert(
                transactionId: recentTxnId,
                productId: '${firstProd.id}',
                name: 'Recent Cash Item',
                price: 10000,
                qty: 1,
              ),
            );

        // Build Working-Set snapshot (default: 30 days, skip stock_movements)
        final Map<String, dynamic> snapshot =
            await SyncSnapshotCodec.buildHostSnapshot(hostDb, now: now);

        expect(snapshot['bootstrapMode'], 'working_set');
        expect(snapshot['historyWindowDays'], 30);
        expect(snapshot['stockMovements'] as List<dynamic>, isEmpty);

        // Install into Client DB via chunked batch inserts
        await SyncSnapshotCodec.installClientSnapshot(clientDb, snapshot);

        final List<ProductRow> clientProds =
            await clientDb.select(clientDb.products).get();
        final List<TransactionRow> clientTxns =
            await clientDb.select(clientDb.transactions).get();
        final List<TransactionItemRow> clientItems =
            await clientDb.select(clientDb.transactionItems).get();
        final List<DebtRow> clientDebts =
            await clientDb.select(clientDb.debts).get();
        final List<DebtPaymentRow> clientPayments =
            await clientDb.select(clientDb.debtPayments).get();
        final List<StockMovementRow> clientMovements =
            await clientDb.select(clientDb.stockMovements).get();

        expect(clientProds, hasLength(610));
        expect(clientMovements, isEmpty);
        // Only the old unpaid debt txn + recent cash txn survive (old paid cash excluded)
        expect(clientTxns, hasLength(2));
        expect(
          clientItems.map((TransactionItemRow i) => i.name),
          unorderedEquals(<String>['Old Unpaid Debt Item', 'Recent Cash Item']),
        );
        expect(clientDebts, hasLength(1));
        expect(clientDebts.first.amount, 50000);
        expect(clientDebts.first.paidAmount, 10000);
        expect(clientPayments, hasLength(1));
        expect(clientPayments.first.note, 'DP lama');
      },
    );
  });
}
