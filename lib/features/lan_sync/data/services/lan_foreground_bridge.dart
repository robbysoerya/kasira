import 'package:flutter/services.dart';

/// Platform channel bridge to the native Android `LanSyncForegroundService`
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

class MethodChannelLanForegroundBridge implements LanForegroundBridge {
  static const MethodChannel _channel =
      MethodChannel('com.robby.pos/lan_sync_service');

  @override
  Future<void> startHostForeground({
    required String title,
    required String subtitle,
  }) async {
    try {
      await _channel.invokeMethod<void>(
        'startHostService',
        <String, String>{'title': title, 'subtitle': subtitle},
      );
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
      await _channel.invokeMethod<void>(
        'updateHostNotification',
        <String, String>{'title': title, 'subtitle': subtitle},
      );
    } on Object {
      // Ignore on unsupported platforms.
    }
  }

  @override
  Future<void> stopHostForeground() async {
    try {
      await _channel.invokeMethod<void>('stopHostService');
    } on Object {
      // Ignore on unsupported platforms.
    }
  }

  @override
  Future<void> openBatteryOptimizationSettings() async {
    try {
      await _channel.invokeMethod<void>('openBatteryOptimizationSettings');
    } on Object {
      // Ignore on unsupported platforms.
    }
  }
}
