import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:expiro/core/database/app_database.dart';
import 'package:expiro/features/reminders/data/local/drift_reminder_local_data_source.dart';
import 'package:expiro/features/reminders/data/repositories/drift_reminder_repository.dart';
import 'package:expiro/features/reminders/domain/expiry_reminder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late DriftReminderLocalDataSource source;
  late DriftReminderRepository repository;

  setUp(() async {
    database = AppDatabase(DatabaseConnection(NativeDatabase.memory()));
    await database.initialize();
    source = DriftReminderLocalDataSource(database);
    repository = DriftReminderRepository(source);
  });

  tearDown(() => database.dispose());

  test(
    'persists active reminders, streams changes, and deactivates them',
    () async {
      final ExpiryReminder reminder = _reminder();
      final StreamIterator<List<ExpiryReminder>> iterator = StreamIterator(
        source.watchActive(),
      );
      expect(await iterator.moveNext(), isTrue);
      expect(iterator.current, isEmpty);

      final Future<bool> changed = iterator.moveNext();
      await Future<void>.delayed(Duration.zero);
      await source.upsert(reminder);

      expect(await changed, isTrue);
      expect(
        iterator.current.single.effectiveReminderAt,
        reminder.snoozedUntil,
      );
      expect((await source.fetchActive()).single.productName, 'Cereal');

      await source.deactivate(
        id: reminder.id,
        updatedAt: DateTime.utc(2026, 8, 1),
      );

      expect(await source.fetchActive(), isEmpty);
      await iterator.cancel();
    },
  );

  test('maps local reminder success through the repository contract', () async {
    final ExpiryReminder reminder = _reminder();

    expect(
      (await repository.save(
        reminder,
      )).fold(onSuccess: (_) => true, onFailure: (_) => false),
      isTrue,
    );
    expect(
      (await repository.readActive()).fold(
        onSuccess: (_) => true,
        onFailure: (_) => false,
      ),
      isTrue,
    );
    expect(
      (await repository.watchActive().first).fold(
        onSuccess: (_) => true,
        onFailure: (_) => false,
      ),
      isTrue,
    );
    expect(
      (await repository.deactivate(
        id: reminder.id,
        updatedAt: DateTime.utc(2026, 8, 1),
      )).fold(onSuccess: (_) => true, onFailure: (_) => false),
      isTrue,
    );
  });
}

ExpiryReminder _reminder() {
  return ExpiryReminder(
    id: 'reminder-1',
    inventoryItemId: 'inventory-1',
    productName: 'Cereal',
    expiryAt: DateTime.utc(2027, 8, 31),
    remindAt: DateTime.utc(2027, 8, 24, 3),
    snoozedUntil: DateTime.utc(2027, 8, 24, 4),
    isActive: true,
    createdAt: DateTime.utc(2026, 7, 31),
    updatedAt: DateTime.utc(2026, 7, 31),
  );
}
