import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/barcode_scanner_sheet.dart';
import '../../../categories/domain/entities/category.dart';
import '../../../categories/presentation/bloc/categories_bloc.dart';
import '../../../lan_sync/presentation/widgets/lan_sync_status_widgets.dart';
import '../../../printer/domain/entities/printer_device.dart';
import '../../../printer/presentation/bloc/printer_bloc.dart';
import '../../../products/domain/entities/product.dart';
import '../../../products/presentation/widgets/product_form_dialog.dart';
import '../../../settings/domain/entities/app_settings.dart';
import '../bloc/cart_bloc.dart';
import '../bloc/catalog_bloc.dart';
import '../bloc/checkout_bloc.dart';
import '../pages/cashier_page.dart';
import '../widgets/cart_payment_panel.dart';
import '../widgets/cashier_dialogs.dart';
import '../widgets/receipt_dialog.dart';

/// View lifecycle and UI-action orchestration for [CashierPage]:
/// controllers, pagination scroll listener, HID barcode scanner, and modal
/// launchers (zero `setState` calls).
mixin CashierPageMixin on State<CashierPage> {
  @protected
  final TextEditingController barcodeController = TextEditingController();
  @protected
  final TextEditingController searchController = TextEditingController();
  @protected
  final FocusNode barcodeFocusNode = FocusNode();
  @protected
  final ScrollController gridScrollController = ScrollController();
  @protected
  final ValueNotifier<bool> barcodeModeNotifier = ValueNotifier<bool>(false);

  final StringBuffer _hidBuffer = StringBuffer();
  DateTime _lastHidKeyAt = DateTime.fromMillisecondsSinceEpoch(0);
  UnknownBarcodeAction _unknownBarcodeAction =
      UnknownBarcodeAction.promptCreate;

  @override
  void initState() {
    super.initState();
    gridScrollController.addListener(_onGridScroll);
    HardwareKeyboard.instance.addHandler(_handleHardwareKey);
    unawaited(_loadUnknownBarcodePolicy());
  }

  Future<void> _loadUnknownBarcodePolicy() async {
    final AppSettingsData settings =
        await widget.settingsRepository.getSettings();
    _unknownBarcodeAction = settings.unknownBarcodeAction;
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleHardwareKey);
    gridScrollController
      ..removeListener(_onGridScroll)
      ..dispose();
    barcodeController.dispose();
    searchController.dispose();
    barcodeFocusNode.dispose();
    barcodeModeNotifier.dispose();
    super.dispose();
  }

  @protected
  void resetGridScroll() {
    if (gridScrollController.hasClients && gridScrollController.offset > 0) {
      gridScrollController.jumpTo(0);
    }
  }

  void _onGridScroll() {
    if (!gridScrollController.hasClients) return;
    final CatalogBloc bloc = context.read<CatalogBloc>();
    if (!bloc.state.canLoadMore) return;
    final double threshold =
        gridScrollController.position.maxScrollExtent - 240;
    if (gridScrollController.position.pixels >= threshold) {
      bloc.add(const CatalogLoadMoreRequested());
    }
  }

  /// Captures USB-OTG / Bluetooth HID barcode scanner keystrokes globally
  /// when no modal dialog or editable field currently owns focus.
  bool _handleHardwareKey(KeyEvent event) {
    if (!mounted || event is! KeyDownEvent) return false;
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return false;

    final FocusNode? primaryFocus = FocusManager.instance.primaryFocus;
    if (primaryFocus != null &&
        primaryFocus != barcodeFocusNode &&
        primaryFocus.context?.widget is EditableText) {
      return false;
    }

    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter) {
      final String buffered = _hidBuffer.toString().trim();
      _hidBuffer.clear();
      if (buffered.isNotEmpty) {
        unawaited(submitBarcode(buffered));
        return true;
      }
      return false;
    }

    final String? ch = event.character;
    if (ch != null && ch.length == 1 && ch.codeUnitAt(0) >= 32) {
      final DateTime now = DateTime.now();
      if (now.difference(_lastHidKeyAt) > const Duration(milliseconds: 250)) {
        _hidBuffer.clear();
      }
      _lastHidKeyAt = now;
      _hidBuffer.write(ch);
      return false;
    }
    return false;
  }

  @protected
  void toggleBarcodeMode() {
    final bool next = !barcodeModeNotifier.value;
    barcodeModeNotifier.value = next;
    if (next) {
      barcodeFocusNode.requestFocus();
    } else {
      barcodeFocusNode.unfocus();
    }
  }

  @protected
  Future<void> openCameraScanner() async {
    FocusScope.of(context).unfocus();
    final String? scanned = widget.onScanBarcode != null
        ? await widget.onScanBarcode!(context)
        : await BarcodeScannerSheet.show(
            context,
            showManualFallback: true,
          );
    if (!mounted || scanned == null) return;
    if (scanned == BarcodeScannerSheet.manualEntrySentinel) {
      if (!barcodeModeNotifier.value) {
        toggleBarcodeMode();
      } else {
        barcodeFocusNode.requestFocus();
      }
      return;
    }
    if (scanned.trim().isNotEmpty) {
      await submitBarcode(scanned);
    }
  }

  @protected
  Future<void> submitBarcode(String rawCode) async {
    final String code = rawCode.trim();
    if (code.isEmpty) return;
    final AppSettingsData settings =
        await widget.settingsRepository.getSettings();
    _unknownBarcodeAction = settings.unknownBarcodeAction;
    if (!mounted) return;
    context.read<CatalogBloc>().add(
          CatalogBarcodeSubmitted(
            code: code,
            unknownAction: _unknownBarcodeAction,
          ),
        );
    barcodeController.clear();
  }

  @protected
  Future<void> openCustomItemDialog() async {
    final CustomProductResult? result = await CustomProductDialog.show(context);
    if (result == null || !mounted) return;
    context.read<CartBloc>().add(
          CartCustomItemAdded(
            name: result.name,
            price: result.price,
            qty: result.qty,
          ),
        );
  }

  @protected
  Future<void> openPhoneCartSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.9,
        child: MultiBlocProvider(
          providers: <BlocProvider<dynamic>>[
            BlocProvider<CartBloc>.value(value: context.read<CartBloc>()),
            BlocProvider<CheckoutBloc>.value(
              value: context.read<CheckoutBloc>(),
            ),
            BlocProvider<PrinterBloc>.value(value: context.read<PrinterBloc>()),
          ],
          child: CartPaymentPanel(
            debtRepository: widget.debtRepository,
            settingsRepository: widget.settingsRepository,
            isBottomSheet: true,
          ),
        ),
      ),
    );
  }

  @protected
  Future<void> handleScanOutcome(
    BuildContext context,
    BarcodeScanOutcome outcome,
  ) async {
    switch (outcome) {
      case BarcodeSingleMatch(:final Product product):
        context.read<CartBloc>().add(CartProductAdded(product));
        AppToast.show(
          context,
          context.l10n.cashierProductAdded(product.name),
          type: ToastType.success,
        );
      case BarcodeUnknownRejected(:final String barcode):
        AppToast.show(
          context,
          context.l10n.cashierBarcodeNotRegistered(barcode),
          type: ToastType.error,
        );
      case BarcodeUnknownPromptCreate(:final String barcode):
        if (LanSyncReader.readIsClientReadOnly(context)) {
          AppToast.show(
            context,
            context.l10n.cashierBarcodeNotRegistered(barcode),
            type: ToastType.error,
          );
          return;
        }
        final List<Category> categories =
            context.read<CategoriesBloc>().state.categories;
        final ProductInput? input = await ProductFormDialog.show(
          context,
          categories: categories,
          title: context.l10n.cashierRegisterNewProduct,
          initialBarcode: barcode,
        );
        if (input != null && context.mounted) {
          context.read<CatalogBloc>().add(CatalogQuickProductCreated(input));
        }
      case BarcodeMultipleMatches(
          :final String barcode,
          :final List<Product> products
        ):
        final bool isWholesale = context.read<CartBloc>().state.isWholesale;
        final Product? picked = await DuplicateBarcodePickerDialog.show(
          context,
          barcode: barcode,
          products: products,
          isWholesale: isWholesale,
        );
        if (picked != null && context.mounted) {
          context.read<CartBloc>().add(CartProductAdded(picked));
          AppToast.show(
            context,
            context.l10n.cashierProductAdded(picked.name),
            type: ToastType.success,
          );
        }
    }
  }

  @protected
  Future<void> handleReceiptReady(
    BuildContext context,
    ReceiptData receipt,
  ) async {
    context.read<CartBloc>().add(const CartCleared());

    final AppSettingsData settings =
        await widget.settingsRepository.getSettings();
    if (!context.mounted) return;

    final StoreProfile storeProfile = settings.toStoreProfile();
    final PrinterBloc printerBloc = context.read<PrinterBloc>();
    final bool hasPrinter = printerBloc.state.isConnected ||
        LanSyncReader.readCanPrintViaHost(context);
    if (settings.autoPrintReceipt &&
        hasPrinter &&
        !printerBloc.state.isPrinting) {
      printerBloc.add(
        PrinterReceiptPrintRequested(receipt: receipt, store: storeProfile),
      );
    }

    await ReceiptDialog.show(
      context,
      receipt: receipt,
      storeProfile: storeProfile,
      title: context.l10n.receiptTitle,
    );
  }
}
