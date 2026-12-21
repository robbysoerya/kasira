import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class SecureStorageService {
  Future<String> getOrCreateDatabaseKey();
  Future<void> writeString(String key, String value);
  Future<String?> readString(String key);
  Future<void> deleteKey(String key);
}

class SecureStorageServiceImpl implements SecureStorageService {
  SecureStorageServiceImpl({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(
                encryptedSharedPreferences: true,
              ),
            );

  static const String _dbKeyStorageKey = 'pos_db_encryption_key_v1';

  final FlutterSecureStorage _storage;
  final Map<String, String?> _cache = <String, String?>{};

  @override
  Future<String> getOrCreateDatabaseKey() async {
    final String? existing = await readString(_dbKeyStorageKey);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }

    final Random random = Random.secure();
    final List<int> bytes = List<int>.generate(32, (_) => random.nextInt(256));
    final String generatedKey = base64UrlEncode(bytes);
    await writeString(_dbKeyStorageKey, generatedKey);
    return generatedKey;
  }

  @override
  Future<void> writeString(String key, String value) async {
    await _storage.write(key: key, value: value);
    _cache[key] = value;
  }

  @override
  Future<String?> readString(String key) async {
    if (_cache.containsKey(key)) {
      return _cache[key];
    }
    final String? value = await _storage.read(key: key);
    _cache[key] = value;
    return value;
  }

  @override
  Future<void> deleteKey(String key) async {
    await _storage.delete(key: key);
    _cache.remove(key);
  }
}
