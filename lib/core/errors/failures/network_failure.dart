part of '../failure.dart';

/// Represents a recoverable remote connectivity or protocol failure.
final class NetworkFailure extends Failure {
  /// Creates a network failure with retry and connectivity context for the UI.
  const NetworkFailure({
    required super.message,
    super.code,
    this.isOffline = false,
    this.isRetryable = false,
  });

  /// Signals that the request can be deferred until connectivity returns.
  final bool isOffline;

  /// Signals that retrying later may reasonably succeed.
  final bool isRetryable;
}
