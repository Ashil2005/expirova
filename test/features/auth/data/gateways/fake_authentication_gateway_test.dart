import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/auth/data/gateways/fake_authentication_gateway.dart';
import 'package:expiro/features/auth/domain/auth_user.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'supports local email, Google, anonymous, and sign-out transitions',
    () async {
      final FakeAuthenticationGateway gateway = FakeAuthenticationGateway();
      final Future<void> emissions = expectLater(
        gateway.watchUser().map<String>(
          (Result<AuthUser?, AuthenticationFailure> result) => result.fold(
            onSuccess: (AuthUser? user) => user?.id ?? 'signed-out',
            onFailure: (_) => 'failure',
          ),
        ),
        emitsInOrder(<Object?>[
          'signed-out',
          startsWith('email-'),
          'google-local-demo',
          'guest-local',
          'signed-out',
          emitsDone,
        ]),
      );
      await Future<void>.delayed(Duration.zero);

      final Result<AuthUser, AuthenticationFailure> invalid = await gateway
          .signInWithEmail(email: 'invalid', password: 'short');
      expect(
        invalid.fold(
          onSuccess: (_) => '',
          onFailure: (AuthenticationFailure failure) => failure.code,
        ),
        'invalid_credentials',
      );

      final Result<AuthUser, AuthenticationFailure> email = await gateway
          .createAccountWithEmail(
            email: 'ALICE@EXAMPLE.ORG',
            password: 'secure-password',
          );
      expect(
        email.fold(
          onSuccess: (AuthUser user) => user.email,
          onFailure: (_) => null,
        ),
        'alice@example.org',
      );

      final Result<AuthUser, AuthenticationFailure> google = await gateway
          .signInWithGoogle();
      expect(
        google.fold(
          onSuccess: (AuthUser user) => user.displayName,
          onFailure: (_) => null,
        ),
        'Demo User',
      );

      final Result<AuthUser, AuthenticationFailure> guest = await gateway
          .continueAnonymously();
      expect(
        guest.fold(
          onSuccess: (AuthUser user) => user.isAnonymous,
          onFailure: (_) => false,
        ),
        isTrue,
      );

      await gateway.signOut();
      await gateway.dispose();
      await emissions;
    },
  );
}
