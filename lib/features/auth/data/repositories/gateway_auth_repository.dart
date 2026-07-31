import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/auth/data/gateways/authentication_gateway.dart';
import 'package:expiro/features/auth/domain/auth_repository.dart';
import 'package:expiro/features/auth/domain/auth_user.dart';

/// Implements the domain authentication contract through a replaceable provider gateway.
final class GatewayAuthRepository implements AuthRepository {
  /// Creates a repository around a gateway that already maps provider errors to results.
  GatewayAuthRepository(this._gateway);

  final AuthenticationGateway _gateway;

  @override
  Future<Result<AuthUser, AuthenticationFailure>> continueAnonymously() {
    return _gateway.continueAnonymously();
  }

  @override
  Future<Result<AuthUser, AuthenticationFailure>> createAccountWithEmail({
    required String email,
    required String password,
  }) {
    return _gateway.createAccountWithEmail(email: email, password: password);
  }

  @override
  Future<Result<AuthUser, AuthenticationFailure>> signInWithEmail({
    required String email,
    required String password,
  }) {
    return _gateway.signInWithEmail(email: email, password: password);
  }

  @override
  Future<Result<AuthUser, AuthenticationFailure>> signInWithGoogle() {
    return _gateway.signInWithGoogle();
  }

  @override
  Future<Result<void, AuthenticationFailure>> signOut() {
    return _gateway.signOut();
  }

  @override
  Stream<Result<AuthUser?, AuthenticationFailure>> watchUser() {
    return _gateway.watchUser();
  }
}
