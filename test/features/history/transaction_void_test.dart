import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_app_mobile/core/database/app_database.dart';
import 'package:pos_app_mobile/core/theme/app_theme.dart';
import 'package:pos_app_mobile/features/cashier/data/repositories/cashier_repository_impl.dart';
import 'package:pos_app_mobile/features/cashier/domain/entities/cart_item.dart';
import 'package:pos_app_mobile/features/cashier/presentation/widgets/receipt_dialog.dart';
import 'package:pos_app_mobile/features/debts/data/repositories/debt_repository_impl.dart';
import 'package:pos_app_mobile/features/debts/domain/entities/customer.dart';
import 'package:pos_app_mobile/features/history/presentation/bloc/history_bloc.dart';
import 'package:pos_app_mobile/features/printer/domain/entities/printer_device.dart';
import 'package:pos_app_mobile/features/printer/presentation/bloc/printer_bloc.dart';
import 'package:pos_app_mobile/features/products/data/repositories/product_repository_impl.dart';
import 'package:pos_app_mobile/features/products/domain/entities/product.dart';
import 'package:pos_app_mobile/features/products/domain/entities/stock_movement.dart';
import 'package:pos_app_mobile/l10n/generated/app_localizations.dart';

class _MockPrinterBloc extends MockBloc<PrinterEvent, PrinterState>
    implements PrinterBloc {}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  group('CashierRepository.voidTransaction (SQLite)', () {
    late AppDatabase db;
    late ProductRepositoryImpl productRepo;
    late CashierRepositoryImpl cashierRepo;
    late DebtRepositoryImpl debtRepo;

    setUp(() {
      db = AppDatabase.inMemory();
      productRepo = ProductRepositoryImpl(db);
      cashierRepo = CashierRepositoryImpl(db);
      debtRepo = DebtRepositoryImpl(db);
    });

    tearDown(() async {
      await db.close();
    });

    test(
      'voiding cash checkout restores tracked stock, logs void movement, and drops revenue',
      () async {
        final Product tracked = (await productRepo.addProduct(
          const ProductInput(
            name: 'Beras 5kg',
            price: 70000,
            wholesalePrice: 68000,
            stock: 10,
            lowStockThreshold: 2,
            trackStock: true,
          ),
        ))
            .dataOrNull!;
        final Product untracked = (await productRepo.addProduct(
          const ProductInput(
            name: 'Es Batu',
            price: 2000,
            wholesalePrice: 2000,
            stock: 0,
            lowStockThreshold: 0,
            trackStock: false,
          ),
        ))
            .dataOrNull!;

        final ReceiptData receipt = (await cashierRepo.createCashCheckout(
          total: 147000,
          payment: 150000,
          change: 3000,
          items: <CartItem>[
            CartItem(
              cartItemId: '${tracked.id}_70000',
              productId: '${tracked.id}',
              name: tracked.name,
              price: 70000,
              qty: 2,
              maxStock: 10,
            ),
            CartItem(
              cartItemId: '${untracked.id}_2000',
              productId: '${untracked.id}',
              name: untracked.name,
              price: 2000,
              qty: 1,
            ),
            const CartItem(
              cartItemId: 'custom_1',
              productId: 'custom_1',
              name: 'Plastik',
              price: 5000,
              qty: 1,
              isCustom: true,
            ),
          ],
        ))
            .dataOrNull!;

        expect((await productRepo.getById(tracked.id))!.stock, 8);
        expect(await productRepo.getStockMovements(untracked.id), isEmpty);

        final voidRes = await cashierRepo.voidTransaction(receipt.transactionId);
        expect(voidRes.isSuccess, isTrue);

        // Tracked stock restored to 10; void movement logged with +2
        expect((await productRepo.getById(tracked.id))!.stock, 10);
        final List<StockMovementRecord> movements =
            await productRepo.getStockMovements(tracked.id);
        expect(movements.length, 2);
        expect(movements.first.kind, StockMovementKind.voidRestore);
        expect(movements.first.delta, 2);
        expect(movements.first.transactionId, receipt.transactionId);

        // Transaction & items deleted; summary returns to 0
        expect(
          await cashierRepo.getTransactionById(receipt.transactionId),
          isNull,
        );
        expect(
          await cashierRepo.getTransactionItems(receipt.transactionId),
          isEmpty,
        );
        final summary = await cashierRepo.getHistoryPeriodSummary();
        expect(summary.transactionCount, 0);
        expect(summary.cashRevenue, 0);
      },
    );

    test(
      'voiding debt checkout atomically removes linked debt, payments, and restores stock',
      () async {
        final Product product = (await productRepo.addProduct(
          const ProductInput(
            name: 'Minyak 2L',
            price: 38000,
            wholesalePrice: 36000,
            stock: 6,
            lowStockThreshold: 2,
            trackStock: true,
          ),
        ))
            .dataOrNull!;
        final Customer customer = (await debtRepo.addCustomer(
          name: 'Bu Sari',
          phone: '08123456789',
        ))
            .dataOrNull!;

        final ReceiptData receipt = (await cashierRepo.createDebtCheckout(
          total: 76000,
          downPayment: 20000,
          customer: customer,
          items: <CartItem>[
            CartItem(
              cartItemId: '${product.id}_38000',
              productId: '${product.id}',
              name: product.name,
              price: 38000,
              qty: 2,
              maxStock: 6,
            ),
          ],
        ))
            .dataOrNull!;

        // Record an additional partial repayment
        final List<Debt> debtsBefore =
            await debtRepo.watchCustomerDebtsWithPayments(customer.id).first;
        expect(debtsBefore.length, 1);
        await debtRepo.recordSinglePayment(
          debt: debtsBefore.first,
          amount: 16000,
          note: 'Cicilan 1',
        );

        expect(await debtRepo.getDebtPaymentsTotalInRange(), 36000);
        expect(await debtRepo.getRemainingDebtInRange(), 40000);
        expect((await productRepo.getById(product.id))!.stock, 4);

        final HistoryBloc historyBloc = HistoryBloc(
          cashierRepository: cashierRepo,
          debtRepository: debtRepo,
        );
        addTearDown(historyBloc.close);
        historyBloc.add(const HistoryLoaded());
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(historyBloc.state.transactionCount, 1);

        historyBloc.add(HistoryTransactionVoidRequested(receipt.transactionId));
        await Future<void>.delayed(const Duration(milliseconds: 80));

        expect(historyBloc.state.feedbackType, HistoryFeedbackType.voided);
        expect(historyBloc.state.transactionCount, 0);
        expect(historyBloc.state.totalRevenue, 0);
        expect(historyBloc.state.expectedCashInDrawer, 0);

        expect((await productRepo.getById(product.id))!.stock, 6);
        expect(
          await debtRepo.watchCustomerDebtsWithPayments(customer.id).first,
          isEmpty,
        );
        expect(await debtRepo.getDebtPaymentsTotalInRange(), 0);
        expect(await debtRepo.getRemainingDebtInRange(), 0);
      },
    );

    test('voiding missing transaction returns ValidationFailure', () async {
      final res = await cashierRepo.voidTransaction(999999);
      expect(res.isFailure, isTrue);
    });
  });

  group('ReceiptDialog void confirmation flow', () {
    testWidgets(
      'shows destructive confirm dialog on reprint and closes after successful void',
      (WidgetTester tester) async {
        final _MockPrinterBloc printerBloc = _MockPrinterBloc();
        whenListen(
          printerBloc,
          const Stream<PrinterState>.empty(),
          initialState: const PrinterState(),
        );

        int voidCallCount = 0;
        final ReceiptData debtReceipt = ReceiptData(
          transactionId: 42,
          createdAt: DateTime(2026, 12, 17, 11, 0),
          total: 50000,
          payment: 10000,
          change: 0,
          paymentType: PaymentMethodType.debt,
          customerName: 'Bu Sari',
          items: const <ReceiptLineItem>[
            ReceiptLineItem(
              productId: '1',
              name: 'Gula 1kg',
              price: 25000,
              qty: 2,
            ),
          ],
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
                body: Builder(
                  builder: (BuildContext context) => ElevatedButton(
                    onPressed: () {
                      ReceiptDialog.show(
                        context,
                        receipt: debtReceipt,
                        storeProfile: const StoreProfile(
                          name: 'Toko Maju',
                          address: 'Jl. Merdeka 1',
                          phone: '08123456789',
                          receiptFooter: 'Terima kasih',
                        ),
                        title: 'Detail #000042',
                        isReprint: true,
                        onVoidTransaction: () async {
                          voidCallCount++;
                          return true;
                        },
                      );
                    },
                    child: const Text('Open Receipt'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Receipt'));
        await tester.pumpAndSettle();

        expect(find.text('Batalkan Transaksi'), findsOneWidget);
        await tester.tap(find.text('Batalkan Transaksi'));
        await tester.pumpAndSettle();

        // Confirmation dialog warns about debt & stock restoration
        expect(find.text('Batalkan Transaksi #000042?'), findsOneWidget);
        expect(find.textContaining('piutang'), findsOneWidget);

        await tester.tap(find.text('Ya, Batalkan'));
        await tester.pumpAndSettle();

        expect(voidCallCount, 1);
        expect(find.byType(ReceiptDialog), findsNothing);
      },
    );

    testWidgets(
      'hides Batalkan Transaksi on fresh checkout receipt',
      (WidgetTester tester) async {
        final _MockPrinterBloc printerBloc = _MockPrinterBloc();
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
            home: BlocProvider<PrinterBloc>.value(
              value: printerBloc,
              child: ReceiptDialog(
                receipt: ReceiptData(
                  transactionId: 1,
                  createdAt: DateTime(2026, 12, 17, 11, 0),
                  total: 10000,
                  payment: 10000,
                  change: 0,
                  paymentType: PaymentMethodType.cash,
                  items: const <ReceiptLineItem>[
                    ReceiptLineItem(
                      productId: '1',
                      name: 'Teh Botol',
                      price: 5000,
                      qty: 2,
                    ),
                  ],
                ),
                storeProfile: const StoreProfile(
                  name: 'Toko Maju',
                  address: 'Jl. Merdeka 1',
                  phone: '08123456789',
                  receiptFooter: 'Terima kasih',
                ),
                title: 'Pembayaran Berhasil',
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Batalkan Transaksi'), findsNothing);
      },
    );
  });
}
