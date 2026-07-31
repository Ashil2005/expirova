part of '../failure.dart';

/// Represents an unexpected condition after its unsafe implementation details were removed.
final class UnexpectedFailure extends Failure {
  /// Creates an unexpected failure.
  const UnexpectedFailure({required super.message, super.code});
}
