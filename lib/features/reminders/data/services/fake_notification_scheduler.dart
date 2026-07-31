import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/reminders/domain/expiry_reminder.dart';
import 'package:expiro/features/reminders/domain/notification_scheduler.dart';

/// Keeps scheduled reminders in memory for tests and development without platform channels.
final class FakeNotificationScheduler implements NotificationScheduler {
  /// Creates a fake scheduler with an optional initial permission decision.
  FakeNotificationScheduler({this.permissionGranted = true});

  /// Controls the deterministic permission result returned to callers.
  bool permissionGranted;
  final Map<String, ExpiryReminder> _scheduled = <String, ExpiryReminder>{};

  /// Exposes scheduled records for assertions without leaking mutable internal state.
  List<ExpiryReminder> get scheduled =>
      List<ExpiryReminder>.unmodifiable(_scheduled.values);

  @override
  Future<Result<void, NotificationFailure>> cancel(String reminderId) async {
    _scheduled.remove(reminderId);
    return const Success<void, NotificationFailure>(null);
  }

  @override
  Future<Result<bool, NotificationFailure>> requestPermission() async {
    return Success<bool, NotificationFailure>(permissionGranted);
  }

  @override
  Future<Result<int, NotificationFailure>> scheduledCount() async {
    return Success<int, NotificationFailure>(_scheduled.length);
  }

  @override
  Future<Result<void, NotificationFailure>> schedule(
    ExpiryReminder reminder,
  ) async {
    if (!permissionGranted) {
      return const FailureResult<void, NotificationFailure>(
        NotificationFailure(
          message: 'Notifications are disabled for this device.',
          code: 'notifications_denied',
        ),
      );
    }
    _scheduled[reminder.id] = reminder;
    return const Success<void, NotificationFailure>(null);
  }
}
