import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pos_app_mobile/core/error/failures.dart';
import 'package:pos_app_mobile/core/theme/app_theme.dart';
import 'package:pos_app_mobile/features/auth/domain/entities/auth_account.dart';
import 'package:pos_app_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:pos_app_mobile/features/backup/presentation/bloc/backup_bloc.dart';
import 'package:pos_app_mobile/features/printer/domain/entities/printer_device.dart';
import 'package:pos_app_mobile/features/printer/presentation/bloc/printer_bloc.dart';
import 'package:pos_app_mobile/features/settings/domain/entities/app_settings.dart';
import 'package:pos_app_mobile/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:pos_app_mobile/features/settings/presentation/pages/settings_page.dart';
import 'package:pos_app_mobile/l10n/generated/app_localizations.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class _MockSettingsBloc extends MockBloc<SettingsEvent, SettingsState>
    implements SettingsBloc {}

class _MockBackupBloc extends MockBloc<BackupEvent, BackupState>
    implements BackupBloc {}

class _MockPrinterBloc extends MockBloc<PrinterEvent, PrinterState>
    implements PrinterBloc {}

void main() {
  late _MockAuthBloc authBloc;
  late _MockSettingsBloc settingsBloc;
  late _MockBackupBloc backupBloc;
  late _MockPrinterBloc printerBloc;

  const PrinterDevice savedPrinter = PrinterDevice(
    id: 'AA:BB:CC:DD:EE:FF',
    name: 'RPP02N',
  );

  setUpAll(() {
    registerFallbackValue(const SettingsQrisImageCleared());
    registerFallbackValue(const SettingsReceiptFooterSaved(''));
    registerFallbackValue(const BackupCloudListRequested());
    registerFallbackValue(const PrinterConnectRequested(savedPrinter));
  });

  setUp(() {
    authBloc = _MockAuthBloc();
    settingsBloc = _MockSettingsBloc();
    backupBloc = _MockBackupBloc();
    printerBloc = _MockPrinterBloc();

    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: const AuthState(
        status: AuthStatus.authenticated,
        account: AuthAccount(
          accountId: 'u1',
          email: 'kasir@toko.id',
          displayName: 'Kasir Utama',
          provider: AuthProviderType.google,
        ),
      ),
    );
  });

  Widget buildHarness() {
    return MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('id'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<SettingsBloc>.value(value: settingsBloc),
          BlocProvider<BackupBloc>.value(value: backupBloc),
          BlocProvider<PrinterBloc>.value(value: printerBloc),
        ],
        child: const SettingsPage(),
      ),
    );
  }

  testWidgets(
      'renders section titles, QRIS Active/Not set copy, QRIS delete confirm, and Receipt Footer preview',
      (WidgetTester tester) async {
    whenListen(
      settingsBloc,
      const Stream<SettingsState>.empty(),
      initialState: const SettingsState(
        isLoaded: true,
        hasQrisImage: true,
        data: AppSettingsData(
          storeName: 'Warung Berkah',
          qrisImagePath: '/nonexistent/qris.png',
          receiptFooter: 'Selamat belanja kembali!',
        ),
      ),
    );
    whenListen(
      backupBloc,
      const Stream<BackupState>.empty(),
      initialState: const BackupState(),
    );
    whenListen(
      printerBloc,
      const Stream<PrinterState>.empty(),
      initialState: const PrinterState(),
    );

    await tester.pumpWidget(buildHarness());
    await tester.pumpAndSettle();

    expect(find.text('TOKO & PEMBAYARAN'), findsOneWidget);
    expect(find.text('PERANGKAT & KASIR'), findsOneWidget);
    expect(find.text('CADANGAN DATA'), findsOneWidget);
    expect(find.text('Aktif'), findsOneWidget);

    // Receipt footer sheet shows live thermal preview + 1-tap default button
    await tester.tap(find.text('Footer Struk'));
    await tester.pumpAndSettle();
    expect(find.text('PRATINJAU STRUK'), findsOneWidget);
    expect(find.text('Gunakan Default'), findsOneWidget);

    await tester.tap(find.text('Gunakan Default'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    verify(
      () => settingsBloc.add(
        const SettingsReceiptFooterSaved('Terima kasih!'),
      ),
    ).called(1);

    // QRIS delete requires confirmation before clearing
    await tester.tap(find.text('Gambar QRIS'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Hapus Gambar QRIS?'), findsOneWidget);
    verifyNever(() => settingsBloc.add(const SettingsQrisImageCleared()));

    await tester.tap(find.text('Ya, Hapus'));
    await tester.pumpAndSettle();
    verify(() => settingsBloc.add(const SettingsQrisImageCleared())).called(1);
  });

  testWidgets(
      'Printer sheet offers 1-tap Reconnect and Cloud Backups sheet shows error state with Retry',
      (WidgetTester tester) async {
    final StreamController<PrinterState> printerStates =
        StreamController<PrinterState>.broadcast();
    addTearDown(printerStates.close);

    whenListen(
      settingsBloc,
      const Stream<SettingsState>.empty(),
      initialState: const SettingsState(isLoaded: true),
    );
    whenListen(
      backupBloc,
      const Stream<BackupState>.empty(),
      initialState: const BackupState(
        failure: OfflineFailure(),
        feedbackType: BackupFeedbackType.error,
      ),
    );
    whenListen(
      printerBloc,
      printerStates.stream,
      initialState: const PrinterState(
        savedDevice: savedPrinter,
        isConnected: false,
      ),
    );

    await tester.pumpWidget(buildHarness());
    await tester.pumpAndSettle();

    expect(find.text('Belum diatur'), findsOneWidget);

    // Open Printer sheet -> 1-tap Reconnect button dispatches PrinterConnectRequested
    await tester.tap(find.text('Printer Bluetooth'));
    await tester.pumpAndSettle();
    expect(find.text('Hubungkan Kembali'), findsOneWidget);
    await tester.tap(find.text('Hubungkan Kembali'));
    await tester.pump();
    verify(() => printerBloc.add(const PrinterConnectRequested(savedPrinter)))
        .called(1);

    // Close Printer sheet
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // Open Backup sheet -> Cloud Backups sheet shows error state + Retry
    await tester.tap(find.text('Backup & Restore'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restore dari Cloud'));
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat daftar backup Cloud'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);
    await tester.tap(find.text('Coba Lagi'));
    await tester.pump();
    verify(() => backupBloc.add(const BackupCloudListRequested())).called(2);
  });
}
