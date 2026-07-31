part of 'app_database.dart';

/// Adds feature preference persistence to [AppDatabase].
extension AppDatabasePreferenceOperations on AppDatabase {
  /// Persists a small non-secret preference through the same backupable store.
  Future<void> writePreference({required String key, required String value}) {
    return _connection.runCustom(
      '''
      INSERT INTO $_preferencesTable (key, value) VALUES (?, ?)
      ON CONFLICT(key) DO UPDATE SET value = excluded.value
    ''',
      <Object?>[key, value],
    );
  }

  /// Reads a nullable preference without imposing a feature-specific default.
  Future<String?> readPreference(String key) async {
    final List<Map<String, Object?>> rows = await _connection.runSelect(
      'SELECT value FROM $_preferencesTable WHERE key = ? LIMIT 1',
      <Object?>[key],
    );
    return rows.isEmpty ? null : rows.first['value'] as String?;
  }
}
