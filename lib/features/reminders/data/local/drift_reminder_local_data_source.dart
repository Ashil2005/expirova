import 'package:expiro/core/database/app_database.dart';
import 'package:expiro/features/reminders/domain/expiry_reminder.dart';

/// Maps reminder records to local SQLite rows without leaking database maps upward.
final class DriftReminderLocalDataSource {
  /// Creates a local reminder source around the application's durable authority.
  DriftReminderLocalDataSource(this._database);

  final AppDatabase _database;

  /// Watches active reminder rows whenever a feature writes local reminder state.
  Stream<List<ExpiryReminder>> watchActive() async* {
    yield await fetchActive();
    await for (final void _ in _database.reminderChanges) {
      yield await fetchActive();
    }
  }

  /// Reads all active reminders ordered by their effective scheduled time.
  Future<List<ExpiryReminder>> fetchActive() async {
    final List<Map<String, Object?>> rows = await _database.readReminderRows();
    return rows.map(_toDomain).toList(growable: false);
  }

  /// Saves a reminder before notification side effects occur.
  Future<void> upsert(ExpiryReminder reminder) {
    return _database.upsertReminderRow(<String, Object?>{
      'id': reminder.id,
      'inventory_id': reminder.inventoryItemId,
      'product_name': reminder.productName,
      'expiry_at': reminder.expiryAt.millisecondsSinceEpoch,
      'remind_at': reminder.remindAt.millisecondsSinceEpoch,
      'snoozed_until': reminder.snoozedUntil?.millisecondsSinceEpoch,
      'is_active': reminder.isActive ? 1 : 0,
      'created_at': reminder.createdAt.millisecondsSinceEpoch,
      'updated_at': reminder.updatedAt.millisecondsSinceEpoch,
    });
  }

  /// Deactivates a persisted reminder without deleting user history.
  Future<void> deactivate({required String id, required DateTime updatedAt}) {
    return _database.deactivateReminderRow(
      id: id,
      updatedAt: updatedAt.toUtc().millisecondsSinceEpoch,
    );
  }

  ExpiryReminder _toDomain(Map<String, Object?> row) {
    return ExpiryReminder(
      id: row['id']! as String,
      inventoryItemId: row['inventory_id']! as String,
      productName: row['product_name']! as String,
      expiryAt: DateTime.fromMillisecondsSinceEpoch(
        row['expiry_at']! as int,
        isUtc: true,
      ),
      remindAt: DateTime.fromMillisecondsSinceEpoch(
        row['remind_at']! as int,
        isUtc: true,
      ),
      snoozedUntil: _dateOrNull(row['snoozed_until']),
      isActive: (row['is_active']! as int) == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row['created_at']! as int,
        isUtc: true,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        row['updated_at']! as int,
        isUtc: true,
      ),
    );
  }

  DateTime? _dateOrNull(Object? value) {
    if (value is! int) {
      return null;
    }
    return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
  }
}
