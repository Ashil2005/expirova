import 'package:expiro/core/config/firebase_runtime_options.dart';
import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/firebase/firebase_bootstrap.dart';
import 'package:expiro/core/result/result.dart';
import 'package:firebase_core/firebase_core.dart';

/// Initializes the default Firebase app only in flavors that opt into configured services.
final class FirebaseCoreBootstrap implements FirebaseBootstrap {
  /// Creates the production bootstrap around the official Firebase Core runtime.
  FirebaseCoreBootstrap();

  @override
  Future<Result<void, UnexpectedFailure>> initialize() async {
    try {
      if (Firebase.apps.isEmpty) {
        final FirebaseRuntimeOptions runtimeOptions =
            FirebaseRuntimeOptions.fromDartDefines();
        final FirebaseOptions? options = runtimeOptions.firebaseOptions;
        if (options == null) {
          await Firebase.initializeApp();
        } else {
          await Firebase.initializeApp(options: options);
        }
      }
      return const Success<void, UnexpectedFailure>(null);
    } on FirebaseException catch (error) {
      return FailureResult<void, UnexpectedFailure>(
        UnexpectedFailure(
          message: 'Firebase configuration is unavailable for this build.',
          code: error.code,
        ),
      );
    } on Object {
      return const FailureResult<void, UnexpectedFailure>(
        UnexpectedFailure(
          message: 'Firebase could not be initialized.',
          code: 'firebase_initialization_failed',
        ),
      );
    }
  }
}
