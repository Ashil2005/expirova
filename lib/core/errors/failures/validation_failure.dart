part of '../failure.dart';

/// Represents a domain validation request that cannot produce an actionable report.
final class ValidationFailure extends Failure {
  /// Creates a validation failure.
  const ValidationFailure({required super.message, super.code});
}
