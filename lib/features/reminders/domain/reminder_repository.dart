import '../../../core/errors/failure.dart';
import '../../../core/result/result.dart';
import 'expiry_reminder.dart';

/// Declares durable reminder operations without coupling feature code to SQLite.
abstract interface class ReminderRepository {
  /// Watches active reminders so scheduled state remains visible after relaunch.
  Stream<Result<List<ExpiryReminder>, StorageFailure>> watchActive();

  /// Reads active reminders for boot-time native schedule reconciliation.
  Future<Result<List<ExpiryReminder>, StorageFailure>> readActive();

  /// Saves the local source-of-truth before a platform alarm is created.
  Future<Result<void, StorageFailure>> save(ExpiryReminder reminder);

  /// Marks a reminder inactive while retaining a durable audit record.
  Future<Result<void, StorageFailure>> deactivate({
    required String id,
    required DateTime updatedAt,
  });
}
