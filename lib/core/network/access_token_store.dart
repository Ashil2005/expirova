/// Persists access tokens behind an interface so credential storage stays replaceable.
abstract interface class AccessTokenStore {
  /// Reads the current bearer token, or null when no authenticated session exists.
  Future<String?> read();

  /// Replaces the current bearer token after a successful authenticated exchange.
  Future<void> write(String token);

  /// Removes the token when the user signs out or a credential becomes invalid.
  Future<void> clear();
}
