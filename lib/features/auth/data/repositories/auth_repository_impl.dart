import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/connectivity_service.dart';
import '../../domain/entities/auth_account.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_datasource.dart';
import '../datasources/cloud_auth_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required this._localDataSource,
    required this._cloudDataSource,
    required this._connectivityService,
  });

  final AuthLocalDataSource _localDataSource;
  final CloudAuthDataSource _cloudDataSource;
  final ConnectivityService _connectivityService;

  @override
  Future<AuthAccount?> getCachedAccount() {
    return _localDataSource.readAccount();
  }

  @override
  Future<Result<AuthAccount>> signInWithCloudProvider() async {
    final bool online = await _connectivityService.isOnline;
    if (!online) {
      return const ErrorResult<AuthAccount>(OfflineFailure());
    }

    try {
      final AuthAccount account = await _cloudDataSource.signIn();
      await _localDataSource.saveAccount(account);
      return Success<AuthAccount>(account);
    } on Object catch (error) {
      return ErrorResult<AuthAccount>(AuthFailure(error.toString()));
    }
  }

  @override
  Future<Result<AuthAccount>> continueOfflineLocal() async {
    const AuthAccount localAccount = AuthAccount(
      provider: AuthProviderType.offlineLocal,
      accountId: 'offline_local',
      email: 'offline@local.device',
      displayName: 'Offline Cashier',
    );
    await _localDataSource.saveAccount(localAccount);
    return const Success<AuthAccount>(localAccount);
  }

  @override
  Future<Result<String>> getCloudDriveAccessToken() async {
    final bool online = await _connectivityService.isOnline;
    if (!online) {
      return const ErrorResult<String>(OfflineFailure());
    }

    try {
      final String token = await _cloudDataSource.requestDriveAccessToken();
      return Success<String>(token);
    } on Object catch (error) {
      return ErrorResult<String>(AuthFailure(error.toString()));
    }
  }

  @override
  Future<Result<void>> signOut() async {
    try {
      final AuthAccount? cached = await _localDataSource.readAccount();
      if (cached != null && cached.supportsCloudBackup) {
        try {
          await _cloudDataSource.signOut();
        } on Object {
          // Best-effort remote sign-out; always clear local session cleanly.
        }
      }
      await _localDataSource.clearAccount();
      return const Success<void>(null);
    } on Object catch (error) {
      return ErrorResult<void>(AuthFailure(error.toString()));
    }
  }
}
