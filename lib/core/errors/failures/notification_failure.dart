part of '../failure.dart';

/// Represents a local notification permission or platform scheduling failure.
final class NotificationFailure extends Failure {
  /// Creates a platform-safe notification failure.
  const NotificationFailure({required super.message, super.code});
}
