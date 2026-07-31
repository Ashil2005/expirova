import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/reminders/data/local/drift_reminder_local_data_source.dart';
import 'package:expiro/features/reminders/domain/expiry_reminder.dart';
import 'package:expiro/features/reminders/domain/reminder_repository.dart';

/// Implements reminder persistence while converting data-source exceptions to typed failures.
final class DriftReminderRepository implements ReminderRepository {
  /// Creates a repository with a replaceable local source for focused tests.
  DriftReminderRepository(this._localDataSource);

  final DriftReminderLocalDataSource _localDataSource;

  @override
  Future<Result<void, StorageFailure>> deactivate({
    required String id,
    required DateTime updatedAt,
  }) async {
    try {
      await _localDataSource.deactivate(id: id, updatedAt: updatedAt);
      return const Success<void, StorageFailure>(null);
    } on Object {
      return const FailureResult<void, StorageFailure>(
        StorageFailure(
          message: 'The expiry reminder could not be stopped.',
          code: 'reminder_deactivate_failed',
        ),
      );
    }
  }

  @override
  Future<Result<List<ExpiryReminder>, StorageFailure>> readActive() async {
    try {
      return Success<List<ExpiryReminder>, StorageFailure>(
        await _localDataSource.fetchActive(),
      );
    } on Object {
      return const FailureResult<List<ExpiryReminder>, StorageFailure>(
        StorageFailure(
          message: 'Expiry reminders could not be loaded.',
          code: 'reminder_read_failed',
        ),
      );
    }
  }

  @override
  Future<Result<void, StorageFailure>> save(ExpiryReminder reminder) async {
    try {
      await _localDataSource.upsert(reminder);
      return const Success<void, StorageFailure>(null);
    } on Object {
      return const FailureResult<void, StorageFailure>(
        StorageFailure(
          message: 'The expiry reminder could not be saved.',
          code: 'reminder_save_failed',
        ),
      );
    }
  }

  @override
  Stream<Result<List<ExpiryReminder>, StorageFailure>> watchActive() async* {
    try {
      await for (final List<ExpiryReminder> reminders
          in _localDataSource.watchActive()) {
        yield Success<List<ExpiryReminder>, StorageFailure>(reminders);
      }
    } on Object {
      yield const FailureResult<List<ExpiryReminder>, StorageFailure>(
        StorageFailure(
          message: 'Expiry reminder updates are temporarily unavailable.',
          code: 'reminder_watch_failed',
        ),
      );
    }
  }
}
