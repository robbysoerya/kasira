import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/config/app_flavor.dart';
import '../core/di/service_locator.dart';
import '../core/error/failure_l10n.dart';
import '../core/extensions/context_extensions.dart';
import '../core/responsive/app_screen.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/app_toast.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../features/cashier/presentation/bloc/cart_bloc.dart';
import '../features/categories/presentation/bloc/categories_bloc.dart';
import '../features/lan_sync/domain/entities/lan_sync_models.dart';
import '../features/lan_sync/presentation/bloc/lan_sync_bloc.dart';
import '../features/printer/presentation/bloc/printer_bloc.dart';
import '../l10n/generated/app_localizations.dart';
import 'router/app_router.dart';
import 'shell/navigation_badge_cubit.dart';

class PosMobileApp extends StatefulWidget {
  const PosMobileApp({required this.flavorConfig, super.key});

  final AppFlavorConfig flavorConfig;

  @override
  State<PosMobileApp> createState() => _PosMobileAppState();
}

class _PosMobileAppState extends State<PosMobileApp>
    with WidgetsBindingObserver {
  late final AuthBloc _authBloc;
  late final LanSyncBloc _lanSyncBloc;
  late final PrinterBloc _printerBloc;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _authBloc = sl<AuthBloc>()..add(const AuthSessionChecked());
    _lanSyncBloc = sl<LanSyncBloc>();
    _printerBloc = sl<PrinterBloc>();
    _router = createAppRouter(
      authBloc: _authBloc,
      flavorConfig: widget.flavorConfig,
    );
    // Defer Bluetooth & LAN background plugins until after the first UI frame
    // to keep cold-start frame delivery smooth on Android.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _lanSyncBloc.add(const LanSyncStarted());
      _printerBloc.add(const PrinterInitialized());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _lanSyncBloc.state.role == LanSyncRole.client) {
      _lanSyncBloc.add(const LanSyncManualSyncRequested());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<AuthBloc>.value(value: _authBloc),
        BlocProvider<LanSyncBloc>.value(value: _lanSyncBloc),
        BlocProvider<PrinterBloc>.value(value: _printerBloc),
        BlocProvider<CartBloc>(
          create: (_) => sl<CartBloc>()..add(const CartStarted()),
        ),
        BlocProvider<CategoriesBloc>(
          create: (_) => sl<CategoriesBloc>()
            ..add(const CategoriesSubscriptionRequested()),
        ),
        BlocProvider<NavigationBadgeCubit>(
          create: (_) => sl<NavigationBadgeCubit>(),
        ),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        title: 'Kasira',
        theme: AppTheme.light(),
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        routerConfig: _router,
        builder: (BuildContext context, Widget? child) {
          return AppScreenScope(
            child: BlocListener<PrinterBloc, PrinterState>(
              listenWhen: (PrinterState prev, PrinterState curr) =>
                  prev.feedbackNonce != curr.feedbackNonce,
              listener: (BuildContext context, PrinterState state) {
                switch (state.feedbackType) {
                  case PrinterFeedbackType.connected:
                    if (state.savedDevice != null) {
                      AppToast.show(
                        context,
                        context.l10n.settingsPrinterConnected(
                          state.savedDevice!.displayName,
                        ),
                        type: ToastType.success,
                      );
                    }
                  case PrinterFeedbackType.disconnected:
                    AppToast.show(
                      context,
                      context.l10n.settingsPrinterDisconnect,
                    );
                  case PrinterFeedbackType.printed:
                    AppToast.show(
                      context,
                      context.l10n.receiptPrintSuccess,
                      type: ToastType.success,
                    );
                  case PrinterFeedbackType.error:
                    final failure = state.failure;
                    if (failure != null) {
                      AppToast.show(
                        context,
                        failure.toLocalizedMessage(context.l10n),
                        type: ToastType.error,
                      );
                    }
                  case PrinterFeedbackType.none:
                    break;
                }
              },
              child: child ?? const SizedBox.shrink(),
            ),
          );
        },
      ),
    );
  }
}
