enum CloudProvider {
  google,
  huawei,
}

class AppFlavorConfig {
  const AppFlavorConfig({
    required this.provider,
    this.googleServerClientId = '',
    this.huaweiAppId = '',
  });

  final CloudProvider provider;
  final String googleServerClientId;
  final String huaweiAppId;
}
