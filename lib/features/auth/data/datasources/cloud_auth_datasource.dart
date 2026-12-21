import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/constants/app_constants.dart';
import '../../domain/entities/auth_account.dart';

abstract interface class CloudAuthDataSource {
  Future<AuthAccount> signIn();
  Future<String> requestDriveAccessToken();
  Future<void> signOut();
}

class GoogleAuthDataSource implements CloudAuthDataSource {
  GoogleAuthDataSource({required this.serverClientId});

  final String serverClientId;
  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: serverClientId.isEmpty ? null : serverClientId,
    );
    _initialized = true;
  }

  @override
  Future<AuthAccount> signIn() async {
    await _ensureInitialized();
    final GoogleSignInAccount account =
        await GoogleSignIn.instance.authenticate(
      scopeHint: <String>[
        'email',
        ...AppConstants.googleDriveScopes,
      ],
    );

    return AuthAccount(
      provider: AuthProviderType.google,
      accountId: account.id,
      email: account.email,
      displayName: account.displayName ?? account.email,
      photoUrl: account.photoUrl,
    );
  }

  @override
  Future<String> requestDriveAccessToken() async {
    await _ensureInitialized();
    final GoogleSignInAuthorizationClient authClient =
        GoogleSignIn.instance.authorizationClient;

    GoogleSignInClientAuthorization? authorization = await authClient
        .authorizationForScopes(AppConstants.googleDriveScopes);

    authorization ??=
        await authClient.authorizeScopes(AppConstants.googleDriveScopes);

    return authorization.accessToken;
  }

  @override
  Future<void> signOut() async {
    await _ensureInitialized();
    await GoogleSignIn.instance.signOut();
  }
}

class HuaweiAuthDataSource implements CloudAuthDataSource {
  HuaweiAuthDataSource({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('com.robby.pos/huawei_auth');

  final MethodChannel _channel;

  @override
  Future<AuthAccount> signIn() async {
    final Map<Object?, Object?>? result =
        await _channel.invokeMapMethod<Object?, Object?>('signIn');
    if (result == null) {
      throw PlatformException(
        code: 'SIGN_IN_CANCELLED',
        message: 'Huawei ID sign-in was cancelled.',
      );
    }

    return AuthAccount(
      provider: AuthProviderType.huawei,
      accountId: (result['unionId'] as String?) ?? '',
      email: (result['email'] as String?) ?? '',
      displayName: (result['displayName'] as String?) ?? 'Huawei User',
      photoUrl: result['avatarUri'] as String?,
    );
  }

  @override
  Future<String> requestDriveAccessToken() async {
    final Map<Object?, Object?>? result =
        await _channel.invokeMapMethod<Object?, Object?>('silentSignIn');
    final String? token = result?['accessToken'] as String?;
    if (token == null || token.isEmpty) {
      throw PlatformException(
        code: 'NO_TOKEN',
        message: 'Huawei Drive access token unavailable.',
      );
    }
    return token;
  }

  @override
  Future<void> signOut() async {
    await _channel.invokeMethod<void>('signOut');
  }
}
