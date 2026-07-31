import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/inventory/domain/inventory_item.dart';
import 'package:expiro/features/reminders/domain/expiry_reminder.dart';
import 'package:expiro/features/reminders/domain/notification_scheduler.dart';
import 'package:expiro/features/reminders/domain/reminder_repository.dart';
import 'package:expiro/features/reminders/domain/reminder_schedule_policy.dart';

/// Coordinates durable reminder records with platform scheduling side effects.
final class ReminderCoordinator {
  /// Creates a coordinator with explicit policy and adapters for deterministic tests.
  ReminderCoordinator({
    required ReminderRepository repository,
    required NotificationScheduler scheduler,
    this.policy = const ReminderSchedulePolicy(),
  }) : _repository = repository,
       _scheduler = scheduler;

  final ReminderRepository _repository;
  final NotificationScheduler _scheduler;

  /// Supplies the schedule rule used when a successful scan creates an inventory item.
  final ReminderSchedulePolicy policy;

  /// Saves and schedules a warning for a newly recognized inventory item.
  Future<Result<ExpiryReminder, Failure>> scheduleForInventoryItem({
    required InventoryItem item,
    required DateTime now,
  }) async {
    final ExpiryReminder reminder = policy.createFor(item: item, now: now);
    final Result<void, StorageFailure> saved = await _repository.save(reminder);
    return await saved.fold(
      onSuccess: (void _) async {
        final Result<void, NotificationFailure> scheduled = await _scheduler
            .schedule(reminder);
        return scheduled.fold(
          onSuccess: (void _) => Success<ExpiryReminder, Failure>(reminder),
          onFailure: (NotificationFailure failure) =>
              FailureResult<ExpiryReminder, Failure>(failure),
        );
      },
      onFailure: (StorageFailure failure) =>
          FailureResult<ExpiryReminder, Failure>(failure),
    );
  }

  /// Applies a user snooze locally before replacing its platform notification.
  Future<Result<ExpiryReminder, Failure>> snooze({
    required ExpiryReminder reminder,
    required Duration duration,
    required DateTime now,
  }) async {
    final ExpiryReminder snoozed = reminder.copyWith(
      snoozedUntil: now.toUtc().add(duration),
      updatedAt: now,
    );
    final Result<void, StorageFailure> saved = await _repository.save(snoozed);
    return await saved.fold(
      onSuccess: (void _) async {
        final Result<void, NotificationFailure> scheduled = await _scheduler
            .schedule(snoozed);
        return scheduled.fold(
          onSuccess: (void _) => Success<ExpiryReminder, Failure>(snoozed),
          onFailure: (NotificationFailure failure) =>
              FailureResult<ExpiryReminder, Failure>(failure),
        );
      },
      onFailure: (StorageFailure failure) =>
          FailureResult<ExpiryReminder, Failure>(failure),
    );
  }

  /// Stops both durable and native schedule state after an explicit user choice.
  Future<Result<void, Failure>> stop({
    required String reminderId,
    required DateTime now,
  }) async {
    final Result<void, StorageFailure> deactivated = await _repository
        .deactivate(id: reminderId, updatedAt: now);
    return await deactivated.fold(
      onSuccess: (void _) async {
        final Result<void, NotificationFailure> cancelled = await _scheduler
            .cancel(reminderId);
        return cancelled.fold(
          onSuccess: (void _) => const Success<void, Failure>(null),
          onFailure: (NotificationFailure failure) =>
              FailureResult<void, Failure>(failure),
        );
      },
      onFailure: (StorageFailure failure) =>
          FailureResult<void, Failure>(failure),
    );
  }

  /// Restores active platform schedules after app launch or device reboot handling.
  Future<Result<void, Failure>> rescheduleActive() async {
    final Result<List<ExpiryReminder>, StorageFailure> active =
        await _repository.readActive();
    return await active.fold(
      onSuccess: (List<ExpiryReminder> reminders) async {
        for (final ExpiryReminder reminder in reminders) {
          final Result<void, NotificationFailure> scheduled = await _scheduler
              .schedule(reminder);
          final Failure? failure = scheduled.fold(
            onSuccess: (void _) => null,
            onFailure: (NotificationFailure value) => value,
          );
          if (failure != null) {
            return FailureResult<void, Failure>(failure);
          }
        }
        return const Success<void, Failure>(null);
      },
      onFailure: (StorageFailure failure) =>
          FailureResult<void, Failure>(failure),
    );
  }
}
