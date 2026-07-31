part of 'result.dart';

/// Carries a typed failure through a result boundary without an exception.
final class FailureResult<T, F extends Failure> extends Result<T, F> {
  /// Creates a failed result.
  const FailureResult(this.failure);

  /// Contains the operation failure.
  final F failure;

  /// Preserves the failure while adapting the unavailable success type.
  @override
  Result<R, F> map<R>(R Function(T value) transform) {
    return FailureResult<R, F>(failure);
  }

  /// Invokes the failure branch because this result contains no value.
  @override
  R fold<R>({
    required R Function(T value) onSuccess,
    required R Function(F failure) onFailure,
  }) {
    return onFailure(failure);
  }
}
