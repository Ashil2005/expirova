import '../../../core/errors/failure.dart';
import '../../../core/result/result.dart';
import 'expiry_reminder.dart';

/// Schedules local expiry notifications behind a portable, mockable feature boundary.
abstract interface class NotificationScheduler {
  /// Requests platform notification permission only after a user-initiated action.
  Future<Result<bool, NotificationFailure>> requestPermission();

  /// Counts native schedules so diagnostics reflects the platform rather than local intent.
  Future<Result<int, NotificationFailure>> scheduledCount();

  /// Schedules one reminder using its effective timezone-aware due instant.
  Future<Result<void, NotificationFailure>> schedule(ExpiryReminder reminder);

  /// Cancels any native notification associated with a locally deactivated reminder.
  Future<Result<void, NotificationFailure>> cancel(String reminderId);
}
