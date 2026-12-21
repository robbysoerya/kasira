import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pos_app_mobile/core/formatting/formatters.dart';
import 'package:pos_app_mobile/core/theme/app_theme.dart';
import 'package:pos_app_mobile/features/cashier/domain/entities/cart_item.dart';
import 'package:pos_app_mobile/features/cashier/presentation/bloc/cart_bloc.dart';
import 'package:pos_app_mobile/features/cashier/presentation/bloc/checkout_bloc.dart';
import 'package:pos_app_mobile/features/cashier/presentation/widgets/cart_payment_panel.dart';
import 'package:pos_app_mobile/features/debts/domain/repositories/debt_repository.dart';
import 'package:pos_app_mobile/features/settings/domain/entities/app_settings.dart';
import 'package:pos_app_mobile/features/settings/domain/repositories/settings_repository.dart';
import 'package:pos_app_mobile/l10n/generated/app_localizations.dart';

class _MockCartBloc extends MockBloc<CartEvent, CartState>
    implements CartBloc {}

class _MockCheckoutBloc extends MockBloc<CheckoutEvent, CheckoutState>
    implements CheckoutBloc {}

class _MockDebtRepository extends Mock implements DebtRepository {}

class _MockSettingsRepository extends Mock implements SettingsRepository {}

void main() {
  late _MockCartBloc cartBloc;
  late _MockCheckoutBloc checkoutBloc;
  late _MockDebtRepository debtRepository;
  late _MockSettingsRepository settingsRepository;

  const CartItem sampleItem = CartItem(
    cartItemId: '1_12000',
    productId: '1',
    name: 'Kopi Susu',
    price: 12000,
    qty: 3,
    categoryId: 2,
    maxStock: 50,
  );

  setUpAll(() {
    registerFallbackValue(const CartCleared());
    registerFallbackValue(const CheckoutPaymentReset());
  });

  setUp(() {
    cartBloc = _MockCartBloc();
    checkoutBloc = _MockCheckoutBloc();
    debtRepository = _MockDebtRepository();
    settingsRepository = _MockSettingsRepository();

    when(() => settingsRepository.getSettings())
        .thenAnswer((_) async => const AppSettingsData());
  });

  Widget buildHarness({bool isBottomSheet = false}) {
    return MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('id'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: MultiBlocProvider(
          providers: <BlocProvider<dynamic>>[
            BlocProvider<CartBloc>.value(value: cartBloc),
            BlocProvider<CheckoutBloc>.value(value: checkoutBloc),
          ],
          child: CartPaymentPanel(
            debtRepository: debtRepository,
            settingsRepository: settingsRepository,
            isBottomSheet: isBottomSheet,
          ),
        ),
      ),
    );
  }

  testWidgets(
      'Step 1 shows wholesale cue, unit breakdown, direct qty edit, and swipe remove',
      (WidgetTester tester) async {
    whenListen(
      cartBloc,
      const Stream<CartState>.empty(),
      initialState: const CartState(
        items: <CartItem>[sampleItem],
        isWholesale: true,
      ),
    );
    whenListen(
      checkoutBloc,
      const Stream<CheckoutState>.empty(),
      initialState: const CheckoutState(),
    );

    await tester.pumpWidget(buildHarness());
    await tester.pumpAndSettle();

    expect(find.text('Grosir'), findsOneWidget);
    expect(find.text('${AppFormatters.currency(12000)} × 3'), findsOneWidget);
    expect(find.text(AppFormatters.currency(36000)), findsWidgets);

    // Tap qty "3" to directly enter qty 10
    await tester.tap(find.text('3'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '10');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    verify(
      () => cartBloc.add(
        const CartItemQuantityUpdated(cartItemId: '1_12000', qty: 10),
      ),
    ).called(1);

    // Swipe item right-to-left to remove
    await tester.drag(find.byType(Dismissible), const Offset(-500, 0));
    await tester.pumpAndSettle();
    verify(() => cartBloc.add(const CartItemRemoved('1_12000'))).called(1);
  });

  testWidgets(
      'Step 2 uses Tunai label, 1-tap cash checkout, and inline DP chips in Debt',
      (WidgetTester tester) async {
    whenListen(
      cartBloc,
      const Stream<CartState>.empty(),
      initialState: const CartState(items: <CartItem>[sampleItem]),
    );
    whenListen(
      checkoutBloc,
      const Stream<CheckoutState>.empty(),
      initialState: const CheckoutState(paymentInput: '50000'),
    );

    await tester.pumpWidget(buildHarness());
    await tester.pumpAndSettle();

    // Advance to Step 2
    await tester.tap(find.text('Lanjutkan Pembayaran'));
    await tester.pumpAndSettle();

    // Segmented tabs read Tunai · QRIS · Hutang
    expect(find.text('Tunai'), findsOneWidget);
    expect(find.text('QRIS'), findsOneWidget);
    expect(find.text('Hutang'), findsOneWidget);

    // 1-tap cash confirm dispatches CheckoutCashSubmitted directly (no 2nd modal)
    final Finder cashCta = find.textContaining('Konfirmasi Pembayaran');
    expect(cashCta, findsOneWidget);
    await tester.tap(cashCta);
    await tester.pumpAndSettle();

    verify(
      () => checkoutBloc.add(
        const CheckoutCashSubmitted(
          total: 36000,
          items: <CartItem>[sampleItem],
        ),
      ),
    ).called(1);

    // Re-open Step 2 and switch to Hutang tab -> quick DP chips & keypad visible
    await tester.tap(find.text('Lanjutkan Pembayaran'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();

    expect(find.text('Tanpa DP'), findsOneWidget);
    await tester.tap(find.textContaining('DP 25%'));
    await tester.pump();
    verify(() => checkoutBloc.add(const CheckoutExactCashApplied(9000)))
        .called(1);

    // Tapping a keypad digit inside Hutang tab also works directly
    final Finder digitFive = find.text('5');
    await tester.ensureVisible(digitFive);
    await tester.tap(digitFive);
    await tester.pump();
    verify(() => checkoutBloc.add(const CheckoutNumpadKeyPressed('5')))
        .called(1);
  });

  testWidgets(
      'Debt tab disables CTA and shows warning when remaining debt is zero',
      (WidgetTester tester) async {
    whenListen(
      cartBloc,
      const Stream<CartState>.empty(),
      initialState: const CartState(items: <CartItem>[sampleItem]),
    );
    whenListen(
      checkoutBloc,
      const Stream<CheckoutState>.empty(),
      // DP 36,000 == total 36,000 -> remaining debt is Rp 0
      initialState: const CheckoutState(paymentInput: '36000'),
    );

    await tester.pumpWidget(buildHarness());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lanjutkan Pembayaran'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Nominal DP sudah melunasi total belanja. Gunakan Tunai atau kurangi DP.',
      ),
      findsOneWidget,
    );

    final FilledButton debtButton = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Pilih Pelanggan — Hutang'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(debtButton.onPressed, isNull);

    // 1-tap recovery switches straight to Cash tab
    await tester.tap(find.text('Pindah ke Tunai'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Konfirmasi Pembayaran'), findsOneWidget);
  });

  testWidgets(
      'Review step shows units, enforces max stock on + and edit dialog, and tags custom items',
      (WidgetTester tester) async {
    const CartItem cappedItem = CartItem(
      cartItemId: '2_15000',
      productId: '2',
      name: 'Teh Tarik',
      price: 15000,
      qty: 5,
      maxStock: 5,
    );
    const CartItem customItem = CartItem(
      cartItemId: 'custom_1',
      productId: 'custom_1',
      name: 'Biaya Kirim',
      price: 10000,
      qty: 1,
      isCustom: true,
    );

    whenListen(
      cartBloc,
      const Stream<CartState>.empty(),
      initialState: const CartState(
        items: <CartItem>[cappedItem, customItem],
      ),
    );
    whenListen(
      checkoutBloc,
      const Stream<CheckoutState>.empty(),
      initialState: const CheckoutState(),
    );

    await tester.pumpWidget(buildHarness());
    await tester.pumpAndSettle();

    // Header shows both SKU count and total units (2 item · 6 pcs)
    expect(find.text('(2 item) · 6 pcs'), findsOneWidget);
    expect(find.text('Maks. stok'), findsOneWidget);
    expect(find.text('Manual'), findsOneWidget);

    // Tapping disabled + on capped item does NOT dispatch quantity update
    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pump();
    verifyNever(
      () => cartBloc.add(
        const CartItemQuantityUpdated(cartItemId: '2_15000', qty: 6),
      ),
    );

    // Direct qty dialog rejects values above available stock inline
    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '9');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Maksimal stok tersedia: 5'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    // Qty == 1 custom item displays delete icon in stepper and offers Undo snackbar
    final Finder rowDeleteButtons = find.descendant(
      of: find.byType(Dismissible).last,
      matching: find.byIcon(Icons.delete_outline_rounded),
    );
    expect(rowDeleteButtons, findsOneWidget);
    await tester.tap(rowDeleteButtons);
    await tester.pumpAndSettle();

    verify(() => cartBloc.add(const CartItemRemoved('custom_1'))).called(1);
    expect(find.text('Biaya Kirim dihapus'), findsOneWidget);
    expect(find.text('Urungkan'), findsOneWidget);

    await tester.tap(find.text('Urungkan'));
    await tester.pump();
    verify(
      () => cartBloc.add(const CartItemRestored(customItem, index: 1)),
    ).called(1);
  });

  testWidgets(
      'Empty review step hides footer and shows contextual recovery CTA',
      (WidgetTester tester) async {
    final HeldCart held = HeldCart(
      id: 'h1',
      note: 'Pak Budi',
      isWholesale: false,
      items: const <CartItem>[sampleItem],
      createdAt: DateTime(2026),
    );
    whenListen(
      cartBloc,
      const Stream<CartState>.empty(),
      initialState: CartState(heldCarts: <HeldCart>[held]),
    );
    whenListen(
      checkoutBloc,
      const Stream<CheckoutState>.empty(),
      initialState: const CheckoutState(),
    );

    await tester.pumpWidget(buildHarness(isBottomSheet: true));
    await tester.pumpAndSettle();

    // Dead footer hidden when cart is empty
    expect(find.text('Lanjutkan Pembayaran'), findsNothing);
    // Contextual held-cart recovery CTA shown
    expect(find.text('Buka Tertahan (1)'), findsOneWidget);

    // Without held carts in bottom-sheet mode, shows "Tambah Produk"
    whenListen(
      cartBloc,
      const Stream<CartState>.empty(),
      initialState: const CartState(),
    );
    await tester.pumpWidget(buildHarness(isBottomSheet: true));
    await tester.pumpAndSettle();
    expect(find.text('Tambah Produk'), findsOneWidget);
  });

  testWidgets(
      'Step 2 resets payment on Debt switch, hides reset on QRIS, supports long-press clear, and shows honest DP',
      (WidgetTester tester) async {
    whenListen(
      cartBloc,
      const Stream<CartState>.empty(),
      initialState: const CartState(items: <CartItem>[sampleItem]),
    );
    whenListen(
      checkoutBloc,
      const Stream<CheckoutState>.empty(),
      initialState: const CheckoutState(paymentInput: '50000'),
    );

    await tester.pumpWidget(buildHarness());
    await tester.pumpAndSettle();

    // Verify EditQuantityDialog pre-selects existing value on open
    await tester.tap(find.text('3'));
    await tester.pumpAndSettle();
    final TextField qtyField = tester.widget<TextField>(find.byType(TextField));
    expect(
      qtyField.controller!.selection,
      const TextSelection(baseOffset: 0, extentOffset: 1),
    );
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    // Enter Step 2 (Tunai)
    await tester.tap(find.text('Lanjutkan Pembayaran'));
    await tester.pumpAndSettle();

    // Cash CTA is clean without unlabeled change number
    expect(find.text('Konfirmasi Pembayaran'), findsOneWidget);

    // Long-press Backspace clears entire input
    final Finder backspaceKey = find.byIcon(Icons.backspace_outlined);
    await tester.ensureVisible(backspaceKey);
    await tester.longPress(backspaceKey);
    await tester.pump();
    verify(() => checkoutBloc.add(const CheckoutPaymentReset())).called(1);

    // Switching to QRIS hides top-right reset icon and refreshes QRIS path
    await tester.tap(find.text('QRIS'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.refresh_rounded), findsNothing);
    verify(() => settingsRepository.getSettings()).called(2);

    // Switching to Hutang resets stale payment and shows honest unclamped DP (Rp 50.000)
    await tester.tap(find.text('Hutang'));
    await tester.pumpAndSettle();
    verify(() => checkoutBloc.add(const CheckoutPaymentReset())).called(1);
    expect(find.text(AppFormatters.currency(50000)), findsOneWidget);

    // Inline DP clear button also resets payment
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();
    verify(() => checkoutBloc.add(const CheckoutPaymentReset())).called(1);

    // 1-tap "Pindah ke Tunai" switches back WITHOUT clearing payment
    await tester.tap(find.text('Pindah ke Tunai'));
    await tester.pumpAndSettle();
    verifyNever(() => checkoutBloc.add(const CheckoutPaymentReset()));
  });
}
