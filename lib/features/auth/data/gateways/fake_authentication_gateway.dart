import 'dart:async';

import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/auth/data/gateways/authentication_gateway.dart';
import 'package:expiro/features/auth/domain/auth_user.dart';

/// Provides a usable local identity adapter when Firebase configuration is intentionally absent.
final class FakeAuthenticationGateway implements AuthenticationGateway {
  /// Creates a local adapter with no authenticated user until an action is selected.
  FakeAuthenticationGateway();

  final StreamController<Result<AuthUser?, AuthenticationFailure>> _changes =
      StreamController<Result<AuthUser?, AuthenticationFailure>>.broadcast();
  AuthUser? _currentUser;

  @override
  Future<Result<AuthUser, AuthenticationFailure>> continueAnonymously() {
    return _setUser(
      const AuthUser(
        id: 'guest-local',
        isAnonymous: true,
        displayName: 'Guest',
      ),
    );
  }

  @override
  Future<Result<AuthUser, AuthenticationFailure>> createAccountWithEmail({
    required String email,
    required String password,
  }) {
    return _signInEmail(email: email, password: password);
  }

  @override
  Future<Result<AuthUser, AuthenticationFailure>> signInWithEmail({
    required String email,
    required String password,
  }) {
    return _signInEmail(email: email, password: password);
  }

  @override
  Future<Result<AuthUser, AuthenticationFailure>> signInWithGoogle() {
    return _setUser(
      const AuthUser(
        id: 'google-local-demo',
        email: 'demo.user@expiro.local',
        displayName: 'Demo User',
        isAnonymous: false,
      ),
    );
  }

  @override
  Future<Result<void, AuthenticationFailure>> signOut() async {
    _currentUser = null;
    _changes.add(const Success<AuthUser?, AuthenticationFailure>(null));
    return const Success<void, AuthenticationFailure>(null);
  }

  @override
  Stream<Result<AuthUser?, AuthenticationFailure>> watchUser() async* {
    yield Success<AuthUser?, AuthenticationFailure>(_currentUser);
    yield* _changes.stream;
  }

  /// Closes the local stream after the development composition scope is disposed.
  Future<void> dispose() => _changes.close();

  Future<Result<AuthUser, AuthenticationFailure>> _setUser(
    AuthUser user,
  ) async {
    _currentUser = user;
    _changes.add(Success<AuthUser?, AuthenticationFailure>(user));
    return Success<AuthUser, AuthenticationFailure>(user);
  }

  Future<Result<AuthUser, AuthenticationFailure>> _signInEmail({
    required String email,
    required String password,
  }) async {
    if (!email.contains('@') || password.length < 6) {
      return const FailureResult<AuthUser, AuthenticationFailure>(
        AuthenticationFailure(
          message:
              'Enter a valid email and a password with at least six characters.',
          code: 'invalid_credentials',
        ),
      );
    }
    return _setUser(
      AuthUser(
        id: 'email-${email.toLowerCase().hashCode}',
        email: email.toLowerCase(),
        displayName: email.split('@').first,
        isAnonymous: false,
      ),
    );
  }
}
