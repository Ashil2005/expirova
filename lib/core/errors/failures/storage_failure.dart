part of '../failure.dart';

/// Represents local persistence or synchronization storage failures.
final class StorageFailure extends Failure {
  /// Creates a storage failure.
  const StorageFailure({required super.message, super.code});
}
