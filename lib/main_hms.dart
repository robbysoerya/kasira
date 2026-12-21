import 'bootstrap.dart';
import 'core/config/app_flavor.dart';

Future<void> main() async {
  await bootstrap(
    const AppFlavorConfig(
      provider: CloudProvider.huawei,
      huaweiAppId: String.fromEnvironment('HUAWEI_APP_ID'),
    ),
  );
}
