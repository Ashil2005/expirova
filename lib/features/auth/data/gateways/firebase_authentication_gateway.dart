import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/auth/data/gateways/authentication_gateway.dart';
import 'package:expiro/features/auth/domain/auth_user.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Adapts Firebase Auth and Google Sign-In while keeping provider types in data only.
final class FirebaseAuthenticationGateway implements AuthenticationGateway {
  /// Creates the adapter with injectable provider clients for integration testing.
  FirebaseAuthenticationGateway({
    required FirebaseAuth firebaseAuth,
    required GoogleSignIn googleSignIn,
  }) : _firebaseAuth = firebaseAuth,
       _googleSignIn = googleSignIn;

  final FirebaseAuth _firebaseAuth;
  final GoogleSignIn _googleSignIn;

  @override
  Future<Result<AuthUser, AuthenticationFailure>> continueAnonymously() async {
    try {
      final UserCredential credential = await _firebaseAuth.signInAnonymously();
      return _credentialResult(credential);
    } on FirebaseAuthException catch (error) {
      return FailureResult<AuthUser, AuthenticationFailure>(
        _failureFromFirebase(error),
      );
    } on Object {
      return _unexpectedFailure();
    }
  }

  @override
  Future<Result<AuthUser, AuthenticationFailure>> createAccountWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential credential = await _firebaseAuth
          .createUserWithEmailAndPassword(email: email, password: password);
      return _credentialResult(credential);
    } on FirebaseAuthException catch (error) {
      return FailureResult<AuthUser, AuthenticationFailure>(
        _failureFromFirebase(error),
      );
    } on Object {
      return _unexpectedFailure();
    }
  }

  @override
  Future<Result<AuthUser, AuthenticationFailure>> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential credential = await _firebaseAuth
          .signInWithEmailAndPassword(email: email, password: password);
      return _credentialResult(credential);
    } on FirebaseAuthException catch (error) {
      return FailureResult<AuthUser, AuthenticationFailure>(
        _failureFromFirebase(error),
      );
    } on Object {
      return _unexpectedFailure();
    }
  }

  @override
  Future<Result<AuthUser, AuthenticationFailure>> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? account = await _googleSignIn.signIn();
      if (account == null) {
        return const FailureResult<AuthUser, AuthenticationFailure>(
          AuthenticationFailure(
            message: 'Google sign-in was cancelled.',
            code: 'google_cancelled',
          ),
        );
      }
      final GoogleSignInAuthentication authentication =
          await account.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: authentication.accessToken,
        idToken: authentication.idToken,
      );
      return _credentialResult(
        await _firebaseAuth.signInWithCredential(credential),
      );
    } on FirebaseAuthException catch (error) {
      return FailureResult<AuthUser, AuthenticationFailure>(
        _failureFromFirebase(error),
      );
    } on Object {
      return _unexpectedFailure();
    }
  }

  @override
  Future<Result<void, AuthenticationFailure>> signOut() async {
    try {
      await _googleSignIn.signOut();
      await _firebaseAuth.signOut();
      return const Success<void, AuthenticationFailure>(null);
    } on FirebaseAuthException catch (error) {
      return FailureResult<void, AuthenticationFailure>(
        _failureFromFirebase(error),
      );
    } on Object {
      return const FailureResult<void, AuthenticationFailure>(
        AuthenticationFailure(
          message: 'Sign-out could not be completed.',
          code: 'sign_out_failed',
        ),
      );
    }
  }

  @override
  Stream<Result<AuthUser?, AuthenticationFailure>> watchUser() async* {
    try {
      await for (final User? user in _firebaseAuth.authStateChanges()) {
        yield Success<AuthUser?, AuthenticationFailure>(
          user == null ? null : _toDomain(user),
        );
      }
    } on FirebaseAuthException catch (error) {
      yield FailureResult<AuthUser?, AuthenticationFailure>(
        _failureFromFirebase(error),
      );
    } on Object {
      yield const FailureResult<AuthUser?, AuthenticationFailure>(
        AuthenticationFailure(
          message: 'Authentication state is temporarily unavailable.',
          code: 'auth_state_failed',
        ),
      );
    }
  }

  Result<AuthUser, AuthenticationFailure> _credentialResult(
    UserCredential credential,
  ) {
    final User? user = credential.user;
    if (user == null) {
      return _unexpectedFailure();
    }
    return Success<AuthUser, AuthenticationFailure>(_toDomain(user));
  }

  AuthUser _toDomain(User user) {
    return AuthUser(
      id: user.uid,
      email: user.email,
      displayName: user.displayName,
      isAnonymous: user.isAnonymous,
    );
  }

  AuthenticationFailure _failureFromFirebase(FirebaseAuthException error) {
    return AuthenticationFailure(
      message: 'Authentication could not be completed. Please try again.',
      code: error.code,
    );
  }

  FailureResult<AuthUser, AuthenticationFailure> _unexpectedFailure() {
    return const FailureResult<AuthUser, AuthenticationFailure>(
      AuthenticationFailure(
        message: 'Authentication is temporarily unavailable.',
        code: 'auth_unexpected',
      ),
    );
  }
}
