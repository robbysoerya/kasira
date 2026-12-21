import 'package:get_it/get_it.dart';

import '../../app/shell/navigation_badge_cubit.dart';
import '../../features/auth/data/datasources/auth_local_datasource.dart';
import '../../features/auth/data/datasources/cloud_auth_datasource.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/backup/data/datasources/cloud_backup_datasource.dart';
import '../../features/backup/data/repositories/backup_repository_impl.dart';
import '../../features/backup/domain/repositories/backup_repository.dart';
import '../../features/backup/presentation/bloc/backup_bloc.dart';
import '../../features/cashier/data/repositories/cashier_repository_impl.dart';
import '../../features/cashier/domain/repositories/cashier_repository.dart';
import '../../features/cashier/presentation/bloc/cart_bloc.dart';
import '../../features/cashier/presentation/bloc/catalog_bloc.dart';
import '../../features/cashier/presentation/bloc/checkout_bloc.dart';
import '../../features/categories/data/repositories/category_repository_impl.dart';
import '../../features/categories/domain/repositories/category_repository.dart';
import '../../features/categories/presentation/bloc/categories_bloc.dart';
import '../../features/debts/data/repositories/debt_repository_impl.dart';
import '../../features/debts/domain/repositories/debt_repository.dart';
import '../../features/debts/presentation/bloc/debts_bloc.dart';
import '../../features/history/presentation/bloc/history_bloc.dart';
import '../../features/lan_sync/data/repositories/lan_sync_repository_impl.dart';
import '../../features/lan_sync/domain/repositories/lan_sync_repository.dart';
import '../../features/lan_sync/presentation/bloc/lan_sync_bloc.dart';
import '../../features/printer/data/repositories/printer_repository_impl.dart';
import '../../features/printer/domain/repositories/printer_repository.dart';
import '../../features/printer/presentation/bloc/printer_bloc.dart';
import '../../features/products/data/repositories/product_repository_impl.dart';
import '../../features/products/domain/repositories/product_repository.dart';
import '../../features/products/presentation/bloc/products_bloc.dart';
import '../../features/settings/data/repositories/settings_repository_impl.dart';
import '../../features/settings/domain/repositories/settings_repository.dart';
import '../../features/settings/presentation/bloc/settings_bloc.dart';
import '../config/app_flavor.dart';
import '../database/app_database.dart';
import '../network/connectivity_service.dart';
import '../security/secure_storage_service.dart';

final GetIt sl = GetIt.instance;

Future<void> setupServiceLocator({
  required AppFlavorConfig flavorConfig,
  required AppDatabase database,
  required SecureStorageService secureStorage,
}) async {
  if (sl.isRegistered<AppDatabase>()) {
    await sl.reset();
  }

  sl
    ..registerSingleton<AppFlavorConfig>(flavorConfig)
    ..registerSingleton<AppDatabase>(database)
    ..registerSingleton<SecureStorageService>(secureStorage)
    ..registerLazySingleton<ConnectivityService>(ConnectivityServiceImpl.new)
    // Auth datasources & repository
    ..registerLazySingleton<AuthLocalDataSource>(
      () => AuthLocalDataSourceImpl(sl<SecureStorageService>()),
    )
    ..registerLazySingleton<CloudAuthDataSource>(() {
      return switch (flavorConfig.provider) {
        CloudProvider.google => GoogleAuthDataSource(
            serverClientId: flavorConfig.googleServerClientId,
          ),
        CloudProvider.huawei => HuaweiAuthDataSource(),
      };
    })
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(
        localDataSource: sl<AuthLocalDataSource>(),
        cloudDataSource: sl<CloudAuthDataSource>(),
        connectivityService: sl<ConnectivityService>(),
      ),
    )
    // Cloud backup datasource
    ..registerLazySingleton<CloudBackupDataSource>(() {
      return switch (flavorConfig.provider) {
        CloudProvider.google => GoogleDriveBackupDataSource(),
        CloudProvider.huawei =>
          HuaweiDriveBackupDataSource(appId: flavorConfig.huaweiAppId),
      };
    })
    // Core feature repositories
    ..registerLazySingleton<CategoryRepository>(
      () => CategoryRepositoryImpl(sl<AppDatabase>()),
    )
    ..registerLazySingleton<ProductRepository>(
      () => ProductRepositoryImpl(sl<AppDatabase>()),
    )
    ..registerLazySingleton<CashierRepository>(
      () => CashierRepositoryImpl(sl<AppDatabase>()),
    )
    ..registerLazySingleton<DebtRepository>(
      () => DebtRepositoryImpl(sl<AppDatabase>()),
    )
    ..registerLazySingleton<SettingsRepository>(
      () => SettingsRepositoryImpl(sl<AppDatabase>()),
    )
    ..registerLazySingleton<PrinterRepository>(
      () => PrinterRepositoryImpl(db: sl<AppDatabase>()),
    )
    ..registerLazySingleton<LanSyncRepository>(
      () => LanSyncRepositoryImpl(
        db: sl<AppDatabase>(),
        secureStorage: sl<SecureStorageService>(),
        printerRepository: sl<PrinterRepository>(),
      ),
    )
    ..registerLazySingleton<BackupRepository>(
      () => BackupRepositoryImpl(
        db: sl<AppDatabase>(),
        authRepository: sl<AuthRepository>(),
        settingsRepository: sl<SettingsRepository>(),
        cloudDataSource: sl<CloudBackupDataSource>(),
      ),
    )
    // Global BLoCs / Cubits
    ..registerLazySingleton<AuthBloc>(
      () => AuthBloc(repository: sl<AuthRepository>()),
    )
    ..registerLazySingleton<PrinterBloc>(
      () => PrinterBloc(
        repository: sl<PrinterRepository>(),
        lanSyncRepository: sl<LanSyncRepository>(),
      ),
    )
    ..registerLazySingleton<LanSyncBloc>(
      () => LanSyncBloc(repository: sl<LanSyncRepository>()),
    )
    ..registerLazySingleton<CartBloc>(
      () => CartBloc(repository: sl<CashierRepository>()),
    )
    ..registerLazySingleton<CategoriesBloc>(
      () => CategoriesBloc(repository: sl<CategoryRepository>()),
    )
    ..registerLazySingleton<NavigationBadgeCubit>(
      () => NavigationBadgeCubit(
        debtRepository: sl<DebtRepository>(),
        productRepository: sl<ProductRepository>(),
        settingsRepository: sl<SettingsRepository>(),
      ),
    )
    // Feature-scoped BLoCs
    ..registerFactory<CatalogBloc>(
      () => CatalogBloc(productRepository: sl<ProductRepository>()),
    )
    ..registerFactory<CheckoutBloc>(
      () => CheckoutBloc(repository: sl<CashierRepository>()),
    )
    ..registerFactory<ProductsBloc>(
      () => ProductsBloc(repository: sl<ProductRepository>()),
    )
    ..registerFactory<HistoryBloc>(
      () => HistoryBloc(
        cashierRepository: sl<CashierRepository>(),
        debtRepository: sl<DebtRepository>(),
      ),
    )
    ..registerFactory<DebtsBloc>(
      () => DebtsBloc(repository: sl<DebtRepository>()),
    )
    ..registerFactory<SettingsBloc>(
      () => SettingsBloc(repository: sl<SettingsRepository>()),
    )
    ..registerFactory<BackupBloc>(
      () => BackupBloc(repository: sl<BackupRepository>()),
    );
}
