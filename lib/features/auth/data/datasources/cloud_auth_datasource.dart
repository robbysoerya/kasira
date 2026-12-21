import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/platform/native_bridges.g.dart';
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
  HuaweiAuthDataSource({HuaweiAuthHostApi? hostApi})
      : _hostApi = hostApi ?? HuaweiAuthHostApi();

  final HuaweiAuthHostApi _hostApi;

  @override
  Future<AuthAccount> signIn() async {
    final HuaweiAuthProfile? profile = await _hostApi.signIn();
    if (profile == null) {
      throw PlatformException(
        code: 'SIGN_IN_CANCELLED',
        message: 'Huawei ID sign-in was cancelled.',
      );
    }

    return AuthAccount(
      provider: AuthProviderType.huawei,
      accountId: profile.unionId,
      email: profile.email,
      displayName:
          profile.displayName.isEmpty ? 'Huawei User' : profile.displayName,
      photoUrl: profile.avatarUri,
    );
  }

  @override
  Future<String> requestDriveAccessToken() async {
    final String? token = await _hostApi.silentSignIn();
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
    await _hostApi.signOut();
  }
}
