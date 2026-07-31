import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/auth/data/gateways/authentication_gateway.dart';
import 'package:expiro/features/auth/data/repositories/gateway_auth_repository.dart';
import 'package:expiro/features/auth/domain/auth_user.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

final class MockAuthenticationGateway extends Mock
    implements AuthenticationGateway {}

void main() {
  late MockAuthenticationGateway gateway;
  late GatewayAuthRepository repository;

  setUp(() {
    gateway = MockAuthenticationGateway();
    repository = GatewayAuthRepository(gateway);
  });

  test('delegates email sign-in and preserves the typed user result', () async {
    const AuthUser user = AuthUser(
      id: 'user-1',
      email: 'team@expiro.dev',
      isAnonymous: false,
    );
    when(
      () => gateway.signInWithEmail(
        email: 'team@expiro.dev',
        password: 'secure-pass',
      ),
    ).thenAnswer(
      (_) async => const Success<AuthUser, AuthenticationFailure>(user),
    );

    final Result<AuthUser, AuthenticationFailure> result = await repository
        .signInWithEmail(email: 'team@expiro.dev', password: 'secure-pass');

    expect(
      result.fold(
        onSuccess: (AuthUser value) => value.id,
        onFailure: (_) => '',
      ),
      'user-1',
    );
    verify(
      () => gateway.signInWithEmail(
        email: 'team@expiro.dev',
        password: 'secure-pass',
      ),
    ).called(1);
  });
}
