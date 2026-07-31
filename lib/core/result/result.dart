import 'package:expiro/core/errors/failure.dart';

part 'failure_result.dart';
part 'success.dart';

/// Represents either a value or a typed failure without throwing across layers.
sealed class Result<T, F extends Failure> {
  /// Creates a result variant.
  const Result();

  /// Transforms a success value while preserving the failure type.
  Result<R, F> map<R>(R Function(T value) transform);

  /// Exhaustively maps both result variants into a caller-owned value.
  R fold<R>({
    required R Function(T value) onSuccess,
    required R Function(F failure) onFailure,
  });
}
