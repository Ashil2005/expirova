import 'package:expiro/core/di/app_database_provider.dart';
import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/reminders/data/local/drift_reminder_local_data_source.dart';
import 'package:expiro/features/reminders/data/repositories/drift_reminder_repository.dart';
import 'package:expiro/features/reminders/data/services/local_notification_scheduler.dart';
import 'package:expiro/features/reminders/data/services/reminder_coordinator.dart';
import 'package:expiro/features/reminders/data/timezone/flutter_time_zone_gateway.dart';
import 'package:expiro/features/reminders/domain/expiry_reminder.dart';
import 'package:expiro/features/reminders/domain/notification_scheduler.dart';
import 'package:expiro/features/reminders/domain/reminder_repository.dart';
import 'package:expiro/features/settings/presentation/settings_providers.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Supplies a platform notification adapter while retaining a replaceable test boundary.
final Provider<NotificationScheduler> notificationSchedulerProvider =
    Provider<NotificationScheduler>((Ref ref) {
      return LocalNotificationScheduler(
        plugin: FlutterLocalNotificationsPlugin(),
        timeZoneGateway: FlutterTimeZoneGateway(),
      );
    });

/// Supplies local-first reminder persistence after the database is initialized.
final FutureProvider<ReminderRepository> reminderRepositoryProvider =
    FutureProvider<ReminderRepository>((Ref ref) async {
      return DriftReminderRepository(
        DriftReminderLocalDataSource(
          await ref.watch(appDatabaseProvider.future),
        ),
      );
    });

/// Streams active reminders and storage failures without throwing into the UI tree.
final StreamProvider<Result<List<ExpiryReminder>, StorageFailure>>
remindersProvider =
    StreamProvider<Result<List<ExpiryReminder>, StorageFailure>>((
      Ref ref,
    ) async* {
      final ReminderRepository repository = await ref.watch(
        reminderRepositoryProvider.future,
      );
      yield* repository.watchActive();
    });

/// Coordinates schedule persistence with local platform alarms.
final FutureProvider<ReminderCoordinator> reminderCoordinatorProvider =
    FutureProvider<ReminderCoordinator>((Ref ref) async {
      return ReminderCoordinator(
        repository: await ref.watch(reminderRepositoryProvider.future),
        scheduler: ref.watch(notificationSchedulerProvider),
      );
    });

/// Restores active native schedules when notifications remain enabled after app startup.
final FutureProvider<Result<void, Failure>> reminderBootstrapProvider =
    FutureProvider<Result<void, Failure>>((Ref ref) async {
      if (!ref.watch(userSettingsControllerProvider).notificationsEnabled) {
        return const Success<void, Failure>(null);
      }
      return (await ref.watch(
        reminderCoordinatorProvider.future,
      )).rescheduleActive();
    });
