import 'bootstrap.dart';
import 'core/config/app_flavor.dart';

Future<void> main() async {
  await bootstrap(
    const AppFlavorConfig(
      provider: CloudProvider.google,
      googleServerClientId: String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID'),
    ),
  );
}
