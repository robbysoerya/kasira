import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasira/core/platform/native_bridges.g.dart';
import 'package:kasira/features/auth/data/datasources/cloud_auth_datasource.dart';
import 'package:kasira/features/auth/domain/entities/auth_account.dart';
import 'package:kasira/features/lan_sync/data/services/lan_foreground_bridge.dart';
import 'package:mocktail/mocktail.dart';

class _MockLanSyncHostApi extends Mock implements LanSyncHostApi {}

class _MockHuaweiAuthHostApi extends Mock implements HuaweiAuthHostApi {}

void main() {
  group('PigeonLanForegroundBridge', () {
    late _MockLanSyncHostApi hostApi;
    late PigeonLanForegroundBridge bridge;

    setUp(() {
      hostApi = _MockLanSyncHostApi();
      bridge = PigeonLanForegroundBridge(hostApi: hostApi);
    });

    test('forwards lifecycle and settings calls to LanSyncHostApi', () async {
      when(() => hostApi.startHostService(any(), any()))
          .thenAnswer((_) async {});
      when(() => hostApi.updateHostNotification(any(), any()))
          .thenAnswer((_) async {});
      when(() => hostApi.stopHostService()).thenAnswer((_) async {});
      when(() => hostApi.openBatteryOptimizationSettings())
          .thenAnswer((_) async {});

      await bridge.startHostForeground(title: 'Host', subtitle: 'Active');
      await bridge.updateHostNotification(title: 'Host', subtitle: '2 peers');
      await bridge.openBatteryOptimizationSettings();
      await bridge.stopHostForeground();

      verify(() => hostApi.startHostService('Host', 'Active')).called(1);
      verify(() => hostApi.updateHostNotification('Host', '2 peers')).called(1);
      verify(() => hostApi.openBatteryOptimizationSettings()).called(1);
      verify(() => hostApi.stopHostService()).called(1);
    });

    test('no-ops gracefully when host platform is unavailable', () async {
      when(() => hostApi.startHostService(any(), any()))
          .thenThrow(MissingPluginException());
      when(() => hostApi.updateHostNotification(any(), any()))
          .thenThrow(MissingPluginException());
      when(() => hostApi.stopHostService()).thenThrow(MissingPluginException());
      when(() => hostApi.openBatteryOptimizationSettings())
          .thenThrow(MissingPluginException());

      await expectLater(
        bridge.startHostForeground(title: 'Host', subtitle: 'Active'),
        completes,
      );
      await expectLater(
        bridge.updateHostNotification(title: 'Host', subtitle: 'Active'),
        completes,
      );
      await expectLater(bridge.stopHostForeground(), completes);
      await expectLater(bridge.openBatteryOptimizationSettings(), completes);
    });
  });

  group('HuaweiAuthDataSource (Pigeon)', () {
    late _MockHuaweiAuthHostApi hostApi;
    late HuaweiAuthDataSource dataSource;

    setUp(() {
      hostApi = _MockHuaweiAuthHostApi();
      dataSource = HuaweiAuthDataSource(hostApi: hostApi);
    });

    test('maps typed HuaweiAuthProfile into AuthAccount', () async {
      when(() => hostApi.signIn()).thenAnswer(
        (_) async => HuaweiAuthProfile(
          unionId: 'hw-123',
          email: 'owner@store.id',
          displayName: 'Toko Maju',
          avatarUri: 'https://example.com/avatar.png',
        ),
      );

      final AuthAccount account = await dataSource.signIn();

      expect(account.provider, AuthProviderType.huawei);
      expect(account.accountId, 'hw-123');
      expect(account.email, 'owner@store.id');
      expect(account.displayName, 'Toko Maju');
      expect(account.photoUrl, 'https://example.com/avatar.png');
    });

    test('falls back to default displayName when empty', () async {
      when(() => hostApi.signIn()).thenAnswer(
        (_) async => HuaweiAuthProfile(
          unionId: 'hw-123',
          email: 'owner@store.id',
          displayName: '',
        ),
      );

      final AuthAccount account = await dataSource.signIn();
      expect(account.displayName, 'Huawei User');
    });

    test('throws SIGN_IN_CANCELLED when host returns null', () async {
      when(() => hostApi.signIn()).thenAnswer((_) async => null);

      await expectLater(
        dataSource.signIn(),
        throwsA(
          isA<PlatformException>().having(
            (PlatformException e) => e.code,
            'code',
            'SIGN_IN_CANCELLED',
          ),
        ),
      );
    });

    test('returns access token from silentSignIn', () async {
      when(() => hostApi.silentSignIn()).thenAnswer((_) async => 'tok-abc');

      expect(await dataSource.requestDriveAccessToken(), 'tok-abc');
    });

    test('throws NO_TOKEN when silentSignIn returns null or empty', () async {
      when(() => hostApi.silentSignIn()).thenAnswer((_) async => '');

      await expectLater(
        dataSource.requestDriveAccessToken(),
        throwsA(
          isA<PlatformException>().having(
            (PlatformException e) => e.code,
            'code',
            'NO_TOKEN',
          ),
        ),
      );
    });

    test('forwards signOut to host API', () async {
      when(() => hostApi.signOut()).thenAnswer((_) async {});

      await dataSource.signOut();

      verify(() => hostApi.signOut()).called(1);
    });
  });
}
