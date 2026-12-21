import '../../../../core/error/result.dart';
import '../entities/auth_account.dart';

abstract interface class AuthRepository {
  Future<AuthAccount?> getCachedAccount();
  Future<Result<AuthAccount>> signInWithCloudProvider();
  Future<Result<AuthAccount>> continueOfflineLocal();
  Future<Result<String>> getCloudDriveAccessToken();
  Future<Result<void>> signOut();
}
