part 'failures/authentication_failure.dart';
part 'failures/network_failure.dart';
part 'failures/notification_failure.dart';
part 'failures/recognition_failure.dart';
part 'failures/storage_failure.dart';
part 'failures/unexpected_failure.dart';
part 'failures/validation_failure.dart';

/// Describes an expected operation failure in a typed, presentation-safe form.
sealed class Failure {
  /// Creates an immutable failure with a user-safe message and optional code.
  const Failure({required this.message, this.code});

  /// Provides a safe summary suitable for mapping to UI copy or telemetry.
  final String message;

  /// Identifies a stable machine-readable failure category when one is available.
  final String? code;
}
