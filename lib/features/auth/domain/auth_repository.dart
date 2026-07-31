import '../../../core/errors/failure.dart';
import '../../../core/result/result.dart';
import 'auth_user.dart';

/// Declares authentication actions without making feature code depend on Firebase.
abstract interface class AuthRepository {
  /// Watches the current principal so navigation can react to provider state changes.
  Stream<Result<AuthUser?, AuthenticationFailure>> watchUser();

  /// Signs in an existing email user through the configured identity provider.
  Future<Result<AuthUser, AuthenticationFailure>> signInWithEmail({
    required String email,
    required String password,
  });

  /// Creates a new email user through the configured identity provider.
  Future<Result<AuthUser, AuthenticationFailure>> createAccountWithEmail({
    required String email,
    required String password,
  });

  /// Signs in using the platform Google account chooser.
  Future<Result<AuthUser, AuthenticationFailure>> signInWithGoogle();

  /// Starts a privacy-preserving guest session while retaining later upgrade capability.
  Future<Result<AuthUser, AuthenticationFailure>> continueAnonymously();

  /// Ends the selected identity session without deleting local offline inventory.
  Future<Result<void, AuthenticationFailure>> signOut();
}
