import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/inventory/domain/inventory_item.dart';
import 'package:expiro/features/inventory/domain/inventory_source.dart';
import 'package:expiro/features/reminders/data/services/reminder_coordinator.dart';
import 'package:expiro/features/reminders/domain/expiry_reminder.dart';
import 'package:expiro/features/reminders/domain/notification_scheduler.dart';
import 'package:expiro/features/reminders/domain/reminder_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

final class _MockReminderRepository extends Mock
    implements ReminderRepository {}

final class _MockNotificationScheduler extends Mock
    implements NotificationScheduler {}

void main() {
  late _MockReminderRepository repository;
  late _MockNotificationScheduler scheduler;
  late ReminderCoordinator coordinator;

  setUpAll(() {
    registerFallbackValue(_reminder());
  });

  setUp(() {
    repository = _MockReminderRepository();
    scheduler = _MockNotificationScheduler();
    when(
      () => scheduler.requestPermission(),
    ).thenAnswer((_) async => const Success<bool, NotificationFailure>(true));
    coordinator = ReminderCoordinator(
      repository: repository,
      scheduler: scheduler,
    );
  });

  test('persists and schedules the full reminder lifecycle', () async {
    when(
      () => repository.save(any()),
    ).thenAnswer((_) async => const Success<void, StorageFailure>(null));
    when(
      () => scheduler.schedule(any()),
    ).thenAnswer((_) async => const Success<void, NotificationFailure>(null));
    when(
      () => repository.deactivate(
        id: any(named: 'id'),
        updatedAt: any(named: 'updatedAt'),
      ),
    ).thenAnswer((_) async => const Success<void, StorageFailure>(null));
    when(
      () => scheduler.cancel(any()),
    ).thenAnswer((_) async => const Success<void, NotificationFailure>(null));
    when(() => repository.readActive()).thenAnswer(
      (_) async => Success<List<ExpiryReminder>, StorageFailure>(
        <ExpiryReminder>[_reminder()],
      ),
    );

    final scheduled = await coordinator.scheduleForInventoryItem(
      item: _item(),
      now: DateTime.utc(2026, 7, 31),
    );
    final ExpiryReminder reminder = scheduled.fold(
      onSuccess: (ExpiryReminder value) => value,
      onFailure: (Failure _) => throw StateError('Expected reminder.'),
    );
    final snoozed = await coordinator.snooze(
      reminder: reminder,
      duration: const Duration(hours: 2),
      now: DateTime.utc(2026, 8, 1),
    );
    final stopped = await coordinator.stop(
      reminderId: reminder.id,
      now: DateTime.utc(2026, 8, 1),
    );
    final restored = await coordinator.rescheduleActive();

    expect(
      snoozed.fold(onSuccess: (_) => true, onFailure: (_) => false),
      isTrue,
    );
    expect(
      stopped.fold(onSuccess: (_) => true, onFailure: (_) => false),
      isTrue,
    );
    expect(
      restored.fold(onSuccess: (_) => true, onFailure: (_) => false),
      isTrue,
    );
    verify(() => scheduler.requestPermission()).called(2);
    verify(() => scheduler.schedule(any())).called(greaterThanOrEqualTo(3));
  });

  test(
    'does not create a durable reminder when Android denies notifications',
    () async {
      when(() => scheduler.requestPermission()).thenAnswer(
        (_) async => const Success<bool, NotificationFailure>(false),
      );

      final denied = await coordinator.scheduleForInventoryItem(
        item: _item(),
        now: DateTime.utc(2026, 7, 31),
      );

      expect(
        denied.fold(
          onSuccess: (_) => '',
          onFailure: (Failure failure) => failure.code,
        ),
        'notification_permission_denied',
      );
      verifyNever(() => repository.save(any()));
      verifyNever(() => scheduler.schedule(any()));
    },
  );

  test('returns typed failures from local and platform side effects', () async {
    when(() => repository.save(any())).thenAnswer(
      (_) async => const FailureResult<void, StorageFailure>(
        StorageFailure(message: 'Disk full', code: 'disk_full'),
      ),
    );
    final saveFailed = await coordinator.scheduleForInventoryItem(
      item: _item(),
      now: DateTime.utc(2026, 7, 31),
    );
    expect(
      saveFailed.fold(
        onSuccess: (_) => '',
        onFailure: (Failure failure) => failure.code,
      ),
      'disk_full',
    );

    when(
      () => repository.save(any()),
    ).thenAnswer((_) async => const Success<void, StorageFailure>(null));
    when(() => scheduler.schedule(any())).thenAnswer(
      (_) async => const FailureResult<void, NotificationFailure>(
        NotificationFailure(message: 'Denied', code: 'notifications_denied'),
      ),
    );
    final scheduleFailed = await coordinator.scheduleForInventoryItem(
      item: _item(),
      now: DateTime.utc(2026, 7, 31),
    );
    expect(
      scheduleFailed.fold(
        onSuccess: (_) => '',
        onFailure: (Failure failure) => failure.code,
      ),
      'notifications_denied',
    );

    when(() => repository.readActive()).thenAnswer(
      (_) async => const FailureResult<List<ExpiryReminder>, StorageFailure>(
        StorageFailure(message: 'Unavailable', code: 'reminder_read_failed'),
      ),
    );
    final readFailed = await coordinator.rescheduleActive();
    expect(
      readFailed.fold(
        onSuccess: (_) => '',
        onFailure: (Failure failure) => failure.code,
      ),
      'reminder_read_failed',
    );
  });
}

InventoryItem _item() {
  return InventoryItem(
    id: 'inventory-1',
    barcode: '8901234567890',
    productName: 'Cereal',
    expiryAt: DateTime.utc(2027, 8, 31),
    quantity: 1,
    confidence: 0.9,
    requiresConfirmation: false,
    source: InventorySource.mobileScan,
    createdAt: DateTime.utc(2026, 7, 31),
    updatedAt: DateTime.utc(2026, 7, 31),
  );
}

ExpiryReminder _reminder() {
  return ExpiryReminder(
    id: 'reminder-1',
    inventoryItemId: 'inventory-1',
    productName: 'Cereal',
    expiryAt: DateTime.utc(2027, 8, 31),
    remindAt: DateTime.utc(2027, 8, 24),
    isActive: true,
    createdAt: DateTime.utc(2026, 7, 31),
    updatedAt: DateTime.utc(2026, 7, 31),
  );
}
