/// Represents an authenticated or anonymous principal without exposing Firebase types.
final class AuthUser {
  /// Creates an immutable user identity suitable for domain and presentation layers.
  const AuthUser({
    required this.id,
    required this.isAnonymous,
    this.email,
    this.displayName,
  });

  /// Stores the stable provider-independent identifier for this person or guest.
  final String id;

  /// Stores a nullable email because anonymous mode intentionally has no address.
  final String? email;

  /// Stores an optional display name supplied by the selected identity provider.
  final String? displayName;

  /// Distinguishes a temporary anonymous session from an accountable sign-in.
  final bool isAnonymous;

  @override
  bool operator ==(Object other) {
    return other is AuthUser &&
        other.id == id &&
        other.email == email &&
        other.displayName == displayName &&
        other.isAnonymous == isAnonymous;
  }

  @override
  int get hashCode => Object.hash(id, email, displayName, isAnonymous);
}
