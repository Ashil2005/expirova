part of 'app_database.dart';

/// Adds offline HTTP operation persistence to [AppDatabase].
extension AppDatabaseOperationOperations on AppDatabase {
  /// Saves a transport operation that must survive offline application restarts.
  Future<void> upsertOperationRow(Map<String, Object?> row) async {
    await _connection.runCustom(
      '''
      INSERT INTO $_operationTable (
        id, method, path, headers_json, body_json, attempt_count,
        next_attempt_at, created_at, last_error
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        attempt_count = excluded.attempt_count,
        next_attempt_at = excluded.next_attempt_at,
        last_error = excluded.last_error
    ''',
      <Object?>[
        row['id'],
        row['method'],
        row['path'],
        row['headers_json'],
        row['body_json'],
        row['attempt_count'],
        row['next_attempt_at'],
        row['created_at'],
        row['last_error'],
      ],
    );
    _operationChanges.add(null);
  }

  /// Reads operations that are ready for a retry at the supplied instant.
  Future<List<Map<String, Object?>>> readDueOperationRows(int now) {
    return _connection.runSelect(
      '''
      SELECT * FROM $_operationTable
      WHERE next_attempt_at <= ?
      ORDER BY created_at ASC
    ''',
      <Object?>[now],
    );
  }

  /// Counts durable operations so field diagnostics can distinguish offline backlog from reachability.
  Future<int> countOperationRows() async {
    final List<Map<String, Object?>> rows = await _connection.runSelect(
      'SELECT COUNT(*) AS operation_count FROM $_operationTable',
      const <Object?>[],
    );
    final Object? value = rows.single['operation_count'];
    return value is num ? value.toInt() : 0;
  }

  /// Removes an operation only after a confirmed remote success.
  Future<void> deleteOperationRow(String id) async {
    await _connection.runDelete(
      'DELETE FROM $_operationTable WHERE id = ?',
      <Object?>[id],
    );
    _operationChanges.add(null);
  }
}
