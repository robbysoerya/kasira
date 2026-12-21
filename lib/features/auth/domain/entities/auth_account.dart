import 'package:equatable/equatable.dart';

enum AuthProviderType {
  google,
  huawei,
  offlineLocal,
}

class AuthAccount extends Equatable {
  const AuthAccount({
    required this.provider,
    required this.accountId,
    required this.email,
    required this.displayName,
    this.photoUrl,
  });

  final AuthProviderType provider;
  final String accountId;
  final String email;
  final String displayName;
  final String? photoUrl;

  bool get supportsCloudBackup =>
      provider == AuthProviderType.google ||
      provider == AuthProviderType.huawei;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'provider': provider.name,
      'accountId': accountId,
      'email': email,
      'displayName': displayName,
      'photoUrl': photoUrl,
    };
  }

  factory AuthAccount.fromJson(Map<String, dynamic> json) {
    final String providerName = (json['provider'] as String?) ?? 'offlineLocal';
    final AuthProviderType provider = AuthProviderType.values.firstWhere(
      (AuthProviderType e) => e.name == providerName,
      orElse: () => AuthProviderType.offlineLocal,
    );
    return AuthAccount(
      provider: provider,
      accountId: (json['accountId'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      displayName: (json['displayName'] as String?) ?? '',
      photoUrl: json['photoUrl'] as String?,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        provider,
        accountId,
        email,
        displayName,
        photoUrl,
      ];
}
