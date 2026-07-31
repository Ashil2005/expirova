part of 'result.dart';

/// Carries a successful operation value through a typed result boundary.
final class Success<T, F extends Failure> extends Result<T, F> {
  /// Creates a successful result.
  const Success(this.value);

  /// Contains the operation output.
  final T value;

  /// Transforms the contained value without changing the failure type.
  @override
  Result<R, F> map<R>(R Function(T value) transform) {
    return Success<R, F>(transform(value));
  }

  /// Invokes the success branch because this result contains a value.
  @override
  R fold<R>({
    required R Function(T value) onSuccess,
    required R Function(F failure) onFailure,
  }) {
    return onSuccess(value);
  }
}
