import '../../../../core/platform/native_bridges.g.dart';

/// Platform bridge to the native Android `LanSyncForegroundService`
/// (`PARTIAL_WAKE_LOCK` + `WifiLock` + persistent notification) so Host Mode
/// stays alive even when the Host phone's screen is locked.
abstract interface class LanForegroundBridge {
  Future<void> startHostForeground({
    required String title,
    required String subtitle,
  });
  Future<void> updateHostNotification({
    required String title,
    required String subtitle,
  });
  Future<void> stopHostForeground();
  Future<void> openBatteryOptimizationSettings();
}

class PigeonLanForegroundBridge implements LanForegroundBridge {
  PigeonLanForegroundBridge({LanSyncHostApi? hostApi})
      : _hostApi = hostApi ?? LanSyncHostApi();

  final LanSyncHostApi _hostApi;

  @override
  Future<void> startHostForeground({
    required String title,
    required String subtitle,
  }) async {
    try {
      await _hostApi.startHostService(title, subtitle);
    } on Object {
      // Gracefully no-op on non-Android platforms or unit tests.
    }
  }

  @override
  Future<void> updateHostNotification({
    required String title,
    required String subtitle,
  }) async {
    try {
      await _hostApi.updateHostNotification(title, subtitle);
    } on Object {
      // Ignore on unsupported platforms.
    }
  }

  @override
  Future<void> stopHostForeground() async {
    try {
      await _hostApi.stopHostService();
    } on Object {
      // Ignore on unsupported platforms.
    }
  }

  @override
  Future<void> openBatteryOptimizationSettings() async {
    try {
      await _hostApi.openBatteryOptimizationSettings();
    } on Object {
      // Ignore on unsupported platforms.
    }
  }
}
