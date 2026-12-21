import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/core/platform/native_bridges.g.dart',
    dartOptions: DartOptions(),
    kotlinOut: 'android/app/src/main/kotlin/com/robbysoerya/kasira/NativeBridges.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.robbysoerya.kasira'),
    dartPackageName: 'kasira',
  ),
)
class HuaweiAuthProfile {
  HuaweiAuthProfile({
    required this.unionId,
    required this.email,
    required this.displayName,
    this.avatarUri,
  });

  final String unionId;
  final String email;
  final String displayName;
  final String? avatarUri;
}

@HostApi()
abstract class LanSyncHostApi {
  void startHostService(String title, String subtitle);
  void updateHostNotification(String title, String subtitle);
  void stopHostService();
  void openBatteryOptimizationSettings();
}

@HostApi()
abstract class HuaweiAuthHostApi {
  @asyncCallback
  HuaweiAuthProfile? signIn();

  @asyncCallback
  String? silentSignIn();

  @asyncCallback
  void signOut();
}
