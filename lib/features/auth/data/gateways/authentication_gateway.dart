import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/auth/domain/auth_user.dart';

/// Defines the provider adapter that a data repository uses for identity actions.
abstract interface class AuthenticationGateway {
  /// Watches provider identity changes as typed results rather than provider exceptions.
  Stream<Result<AuthUser?, AuthenticationFailure>> watchUser();

  /// Delegates existing email sign-in to the active provider.
  Future<Result<AuthUser, AuthenticationFailure>> signInWithEmail({
    required String email,
    required String password,
  });

  /// Delegates account creation to the active provider.
  Future<Result<AuthUser, AuthenticationFailure>> createAccountWithEmail({
    required String email,
    required String password,
  });

  /// Delegates Google account selection and credential exchange to the active provider.
  Future<Result<AuthUser, AuthenticationFailure>> signInWithGoogle();

  /// Delegates anonymous session creation to the active provider.
  Future<Result<AuthUser, AuthenticationFailure>> continueAnonymously();

  /// Delegates provider sign-out without leaking provider exceptions.
  Future<Result<void, AuthenticationFailure>> signOut();
}
