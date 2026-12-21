import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_flavor.dart';
import '../../core/di/service_locator.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/pages/auth_page.dart';
import '../../features/backup/presentation/bloc/backup_bloc.dart';
import '../../features/cashier/domain/repositories/cashier_repository.dart';
import '../../features/cashier/presentation/bloc/catalog_bloc.dart';
import '../../features/cashier/presentation/bloc/checkout_bloc.dart';
import '../../features/cashier/presentation/pages/cashier_page.dart';
import '../../features/categories/presentation/pages/categories_page.dart';
import '../../features/debts/domain/repositories/debt_repository.dart';
import '../../features/debts/presentation/bloc/debts_bloc.dart';
import '../../features/debts/presentation/pages/debts_page.dart';
import '../../features/history/presentation/bloc/history_bloc.dart';
import '../../features/history/presentation/pages/history_page.dart';
import '../../features/products/presentation/bloc/products_bloc.dart';
import '../../features/products/presentation/pages/products_page.dart';
import '../../features/settings/domain/repositories/settings_repository.dart';
import '../../features/settings/presentation/bloc/settings_bloc.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../shell/adaptive_shell.dart';

abstract final class AppRoutes {
  static const String auth = '/auth';
  static const String cashier = '/cashier';
  static const String products = '/products';
  static const String categories = '/categories';
  static const String history = '/history';
  static const String debts = '/debts';
  static const String settings = '/settings';
}

GoRouter createAppRouter({
  required AuthBloc authBloc,
  required AppFlavorConfig flavorConfig,
}) {
  return GoRouter(
    initialLocation: AppRoutes.cashier,
    refreshListenable: _BlocStreamRefreshListenable(authBloc.stream),
    redirect: (BuildContext context, GoRouterState state) {
      final AuthStatus status = authBloc.state.status;
      final bool onAuthRoute = state.matchedLocation == AppRoutes.auth;

      if (status == AuthStatus.initial) return null;
      if (status == AuthStatus.unauthenticated && !onAuthRoute) {
        return AppRoutes.auth;
      }
      if (status == AuthStatus.authenticated && onAuthRoute) {
        return AppRoutes.cashier;
      }
      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.auth,
        builder: (_, _) => AuthPage(flavorConfig: flavorConfig),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, StatefulNavigationShell navigationShell) {
          return AdaptiveShell(navigationShell: navigationShell);
        },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.cashier,
                pageBuilder: (_, _) => NoTransitionPage<void>(
                  child: MultiBlocProvider(
                    providers: <BlocProvider<dynamic>>[
                      BlocProvider<CatalogBloc>(
                        create: (_) =>
                            sl<CatalogBloc>()..add(const CatalogStarted()),
                      ),
                      BlocProvider<CheckoutBloc>(
                        create: (_) => sl<CheckoutBloc>(),
                      ),
                    ],
                    child: CashierPage(
                      debtRepository: sl<DebtRepository>(),
                      settingsRepository: sl<SettingsRepository>(),
                    ),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.products,
                pageBuilder: (_, _) => NoTransitionPage<void>(
                  child: BlocProvider<ProductsBloc>(
                    create: (_) =>
                        sl<ProductsBloc>()..add(const ProductsStarted()),
                    child: const ProductsPage(),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.categories,
                pageBuilder: (_, _) => const NoTransitionPage<void>(
                  child: CategoriesPage(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.history,
                pageBuilder: (_, _) => NoTransitionPage<void>(
                  child: BlocProvider<HistoryBloc>(
                    create: (_) =>
                        sl<HistoryBloc>()..add(const HistoryLoaded()),
                    child: HistoryPage(
                      cashierRepository: sl<CashierRepository>(),
                      debtRepository: sl<DebtRepository>(),
                      settingsRepository: sl<SettingsRepository>(),
                    ),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.debts,
                pageBuilder: (_, _) => NoTransitionPage<void>(
                  child: BlocProvider<DebtsBloc>(
                    create: (_) => sl<DebtsBloc>()..add(const DebtsStarted()),
                    child: DebtsPage(
                      cashierRepository: sl<CashierRepository>(),
                      settingsRepository: sl<SettingsRepository>(),
                    ),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.settings,
                pageBuilder: (_, _) => NoTransitionPage<void>(
                  child: MultiBlocProvider(
                    providers: <BlocProvider<dynamic>>[
                      BlocProvider<SettingsBloc>(
                        create: (_) =>
                            sl<SettingsBloc>()..add(const SettingsStarted()),
                      ),
                      BlocProvider<BackupBloc>(
                        create: (_) => sl<BackupBloc>(),
                      ),
                    ],
                    child: const SettingsPage(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

class _BlocStreamRefreshListenable extends ChangeNotifier {
  _BlocStreamRefreshListenable(Stream<dynamic> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _sub;

  @override
  void dispose() {
    unawaited(_sub.cancel());
    super.dispose();
  }
}
