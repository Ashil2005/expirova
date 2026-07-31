import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/firebase/firebase_bootstrap.dart';
import 'package:expiro/core/result/result.dart';

/// Keeps local development runnable when Firebase project files are intentionally absent.
final class FakeFirebaseBootstrap implements FirebaseBootstrap {
  /// Creates the no-network bootstrap used by unconfigured development composition.
  const FakeFirebaseBootstrap();

  @override
  Future<Result<void, UnexpectedFailure>> initialize() async {
    return const Success<void, UnexpectedFailure>(null);
  }
}
