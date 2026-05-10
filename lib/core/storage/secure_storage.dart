import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Interfaccia astratta per salvare dati sensibili.
/// Il resto dell'app non deve sapere che sotto usiamo FlutterSecureStorage.
abstract class SecureStorage {
  Future<void> saveAccessToken(String token);

  Future<String?> getAccessToken();

  Future<void> deleteAccessToken();

  Future<void> saveRefreshToken(String token);

  Future<String?> getRefreshToken();

  Future<void> deleteRefreshToken();

  Future<void> clearAll();
}

/// Implementazione concreta dello storage sicuro.
/// Qui salviamo access token e refresh token.
class SecureStorageImpl implements SecureStorage {
  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';

  final FlutterSecureStorage _storage;

  SecureStorageImpl({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<void> saveAccessToken(String token) {
    return _storage.write(key: _accessTokenKey, value: token);
  }

  @override
  Future<String?> getAccessToken() {
    return _storage.read(key: _accessTokenKey);
  }

  @override
  Future<void> deleteAccessToken() {
    return _storage.delete(key: _accessTokenKey);
  }

  @override
  Future<void> saveRefreshToken(String token) {
    return _storage.write(key: _refreshTokenKey, value: token);
  }

  @override
  Future<String?> getRefreshToken() {
    return _storage.read(key: _refreshTokenKey);
  }

  @override
  Future<void> deleteRefreshToken() {
    return _storage.delete(key: _refreshTokenKey);
  }

  @override
  Future<void> clearAll() {
    return _storage.deleteAll();
  }
}
