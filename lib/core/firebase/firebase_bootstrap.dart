import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';

/// Defines Firebase startup independently so unconfigured builds can use local fakes.
abstract interface class FirebaseBootstrap {
  /// Initializes Firebase once and returns a typed configuration failure when unavailable.
  Future<Result<void, UnexpectedFailure>> initialize();
}
