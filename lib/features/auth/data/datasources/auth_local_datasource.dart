import 'dart:convert';

import '../../../../core/security/secure_storage_service.dart';
import '../../domain/entities/auth_account.dart';

abstract interface class AuthLocalDataSource {
  Future<AuthAccount?> readAccount();
  Future<void> saveAccount(AuthAccount account);
  Future<void> clearAccount();
}

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  AuthLocalDataSourceImpl(this._secureStorage);

  static const String _accountStorageKey = 'pos_auth_account_v1';

  final SecureStorageService _secureStorage;

  @override
  Future<AuthAccount?> readAccount() async {
    final String? raw = await _secureStorage.readString(_accountStorageKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AuthAccount.fromJson(decoded);
      }
      return null;
    } on Object {
      return null;
    }
  }

  @override
  Future<void> saveAccount(AuthAccount account) {
    return _secureStorage.writeString(
      _accountStorageKey,
      jsonEncode(account.toJson()),
    );
  }

  @override
  Future<void> clearAccount() {
    return _secureStorage.deleteKey(_accountStorageKey);
  }
}
