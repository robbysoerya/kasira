import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/error/failure_l10n.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/barcode_scanner_sheet.dart';
import '../../../debts/domain/repositories/debt_repository.dart';
import '../../../lan_sync/presentation/widgets/lan_sync_status_widgets.dart';
import '../../../printer/domain/entities/printer_device.dart';
import '../../../settings/domain/repositories/settings_repository.dart';
import '../bloc/cart_bloc.dart';
import '../bloc/catalog_bloc.dart';
import '../bloc/checkout_bloc.dart';
import '../mixins/cashier_page_mixin.dart';
import '../widgets/cart_payment_panel.dart';
import '../widgets/cashier_catalog_widgets.dart';

/// Cashier screen supporting Tablet split-pane and Phone visual catalog +
/// 2-step checkout bottom sheet.
///
/// UI functions & lifecycle live in [CashierPageMixin]; this file focuses
/// strictly on declarative view composition (zero `setState` calls).
class CashierPage extends StatefulWidget {
  const CashierPage({
    required this.debtRepository,
    required this.settingsRepository,
    super.key,
    this.onScanBarcode,
  });

  final DebtRepository debtRepository;
  final SettingsRepository settingsRepository;
  final BarcodeScannerInvoker? onScanBarcode;

  @override
  State<CashierPage> createState() => _CashierPageState();
}

class _CashierPageState extends State<CashierPage> with CashierPageMixin {
  @override
  Widget build(BuildContext context) {
    final bool isSplitView = context.isExpanded;

    return MultiBlocListener(
      listeners: <BlocListener<dynamic, dynamic>>[
        BlocListener<CatalogBloc, CatalogState>(
          listenWhen: (CatalogState prev, CatalogState curr) =>
              prev.activeCategoryId != curr.activeCategoryId ||
              prev.searchQuery != curr.searchQuery,
          listener: (_, _) => resetGridScroll(),
        ),
        BlocListener<CatalogBloc, CatalogState>(
          listenWhen: (CatalogState prev, CatalogState curr) =>
              prev.scanNonce != curr.scanNonce && curr.scanOutcome != null,
          listener: (BuildContext context, CatalogState state) {
            final BarcodeScanOutcome? outcome = state.scanOutcome;
            if (outcome != null) {
              handleScanOutcome(context, outcome);
            }
          },
        ),
        BlocListener<CartBloc, CartState>(
          listenWhen: (CartState prev, CartState curr) =>
              prev.noticeNonce != curr.noticeNonce,
          listener: (BuildContext context, CartState state) {
            if (state.notice == CartNotice.outOfStock) {
              AppToast.show(
                context,
                context.l10n.cashierOutOfStock,
                type: ToastType.error,
              );
            } else if (state.notice == CartNotice.held) {
              AppToast.show(
                context,
                context.l10n.cashierHoldSuccess,
                type: ToastType.success,
              );
            }
          },
        ),
        BlocListener<CheckoutBloc, CheckoutState>(
          listenWhen: (CheckoutState prev, CheckoutState curr) =>
              prev.receiptNonce != curr.receiptNonce &&
              curr.lastReceipt != null,
          listener: (BuildContext context, CheckoutState state) {
            final ReceiptData? receipt = state.lastReceipt;
            if (receipt != null) {
              handleReceiptReady(context, receipt);
            }
          },
        ),
        BlocListener<CheckoutBloc, CheckoutState>(
          listenWhen: (CheckoutState prev, CheckoutState curr) =>
              prev.errorNonce != curr.errorNonce && curr.failure != null,
          listener: (BuildContext context, CheckoutState state) {
            final failure = state.failure;
            if (failure != null) {
              AppToast.show(
                context,
                failure.toLocalizedMessage(context.l10n),
                type: ToastType.error,
              );
            }
          },
        ),
      ],
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Row(
          children: <Widget>[
            Expanded(
              flex: 14,
              child: Column(
                children: <Widget>[
                  ColoredBox(
                    color: AppColors.surface,
                    child: SafeArea(
                      bottom: false,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const LanSyncStatusBanner(),
                          CashierTopHeader(
                            searchController: searchController,
                            barcodeController: barcodeController,
                            barcodeFocusNode: barcodeFocusNode,
                            barcodeModeNotifier: barcodeModeNotifier,
                            onToggleBarcodeMode: toggleBarcodeMode,
                            onOpenCameraScanner: openCameraScanner,
                            onBarcodeSubmit: submitBarcode,
                            onAddManualProduct: openCustomItemDialog,
                          ),
                          const CategoryAndWholesaleBar(),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: ProductCatalogGrid(
                      scrollController: gridScrollController,
                    ),
                  ),
                  if (!isSplitView)
                    FloatingPhoneCartBar(onOpenCart: openPhoneCartSheet),
                ],
              ),
            ),
            if (isSplitView) ...<Widget>[
              const VerticalDivider(width: 1, thickness: 1),
              Expanded(
                flex: 10,
                child: ColoredBox(
                  color: AppColors.surface,
                  child: SafeArea(
                    bottom: false,
                    child: CartPaymentPanel(
                      debtRepository: widget.debtRepository,
                      settingsRepository: widget.settingsRepository,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
