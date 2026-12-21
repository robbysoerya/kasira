import 'dart:async';
import 'dart:io';

import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'app/app.dart';
import 'core/config/app_flavor.dart';
import 'core/database/app_database.dart';
import 'core/di/service_locator.dart';
import 'core/security/secure_storage_service.dart';

Future<void> bootstrap(AppFlavorConfig flavorConfig) async {
  WidgetsFlutterBinding.ensureInitialized();

  final SecureStorageService secureStorage = SecureStorageServiceImpl();

  // Run independent startup I/O concurrently to minimize pre-first-frame time.
  final (
    void _,
    String dbKey,
    Directory docsDir,
  ) = await (
    initializeDateFormatting('id_ID'),
    secureStorage.getOrCreateDatabaseKey(),
    getApplicationDocumentsDirectory(),
  ).wait;

  final AppDatabase database = await AppDatabase.openEncrypted(
    encryptionKey: dbKey,
    directory: docsDir,
  );

  await setupServiceLocator(
    flavorConfig: flavorConfig,
    database: database,
    secureStorage: secureStorage,
  );

  runApp(PosMobileApp(flavorConfig: flavorConfig));

  // Defer non-critical platform-thread window operations until after frame 1
  // so Android Choreographer doesn't drop launch frames during mode switch.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(_configureDevicePostFrame());
  });
}

Future<void> _configureDevicePostFrame() async {
  await Future.wait<void>(<Future<void>>[
    () async {
      try {
        await FlutterDisplayMode.setHighRefreshRate();
      } on Object {
        // Gracefully fallback to system default refresh rate.
      }
    }(),
    () async {
      try {
        await WakelockPlus.enable();
      } on Object {
        // Non-fatal on emulators/unsupported surfaces.
      }
    }(),
  ]);
}
