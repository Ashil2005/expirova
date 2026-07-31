import 'package:expiro/core/di/firebase_providers.dart';
import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/auth/domain/auth_repository.dart';
import 'package:expiro/features/auth/domain/auth_user.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Streams identity and authentication failures without exposing provider exceptions to screens.
final StreamProvider<Result<AuthUser?, AuthenticationFailure>>
authUserProvider = StreamProvider<Result<AuthUser?, AuthenticationFailure>>((
  Ref ref,
) {
  final AuthRepository repository = ref.watch(authRepositoryProvider);
  return repository.watchUser();
});
