part of 'app_database.dart';

/// Adds durable reminder storage and change notifications to [AppDatabase].
extension AppDatabaseReminderOperations on AppDatabase {
  /// Reads active reminders ordered by their next due time.
  Future<List<Map<String, Object?>>> readReminderRows() {
    return _connection.runSelect(
      'SELECT * FROM $_reminderTable WHERE is_active = 1 ORDER BY remind_at ASC',
      const <Object?>[],
    );
  }

  /// Inserts or updates a reminder before notification scheduling occurs.
  Future<void> upsertReminderRow(Map<String, Object?> row) async {
    await _connection.runCustom(
      '''
      INSERT INTO $_reminderTable (
        id, inventory_id, product_name, expiry_at, remind_at, snoozed_until,
        is_active, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        product_name = excluded.product_name,
        expiry_at = excluded.expiry_at,
        remind_at = excluded.remind_at,
        snoozed_until = excluded.snoozed_until,
        is_active = excluded.is_active,
        updated_at = excluded.updated_at
    ''',
      <Object?>[
        row['id'],
        row['inventory_id'],
        row['product_name'],
        row['expiry_at'],
        row['remind_at'],
        row['snoozed_until'],
        row['is_active'],
        row['created_at'],
        row['updated_at'],
      ],
    );
    _reminderChanges.add(null);
  }

  /// Deactivates a reminder so it cannot be rescheduled at application boot.
  Future<void> deactivateReminderRow({
    required String id,
    required int updatedAt,
  }) async {
    await _connection.runUpdate(
      'UPDATE $_reminderTable SET is_active = 0, updated_at = ? WHERE id = ?',
      <Object?>[updatedAt, id],
    );
    _reminderChanges.add(null);
  }

  Future<void> _createRemindersTable() {
    return _connection.runCustom('''
      CREATE TABLE IF NOT EXISTS $_reminderTable (
        id TEXT PRIMARY KEY,
        inventory_id TEXT NOT NULL,
        product_name TEXT NOT NULL,
        expiry_at INTEGER NOT NULL,
        remind_at INTEGER NOT NULL,
        snoozed_until INTEGER,
        is_active INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
  }
}
