import 'package:expiro/core/network/access_token_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores bearer tokens in platform-protected storage rather than the local database.
final class SecureAccessTokenStore implements AccessTokenStore {
  /// Creates a store with injectable plugin access for platform and unit-test adapters.
  SecureAccessTokenStore(this._storage);

  static const String _tokenKey = 'expiro.access_token';
  final FlutterSecureStorage _storage;

  @override
  Future<void> clear() => _storage.delete(key: _tokenKey);

  @override
  Future<String?> read() => _storage.read(key: _tokenKey);

  @override
  Future<void> write(String token) =>
      _storage.write(key: _tokenKey, value: token);
}
