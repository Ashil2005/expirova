part of '../failure.dart';

/// Represents a recoverable remote connectivity or protocol failure.
final class NetworkFailure extends Failure {
  /// Creates a network failure.
  const NetworkFailure({required super.message, super.code});
}
