part of 'app_database.dart';

/// Adds anonymized training-feedback storage to [AppDatabase].
extension AppDatabaseFeedbackOperations on AppDatabase {
  /// Reads feedback awaiting upload in deterministic creation order.
  Future<List<Map<String, Object?>>> readFeedbackRows() {
    return _connection.runSelect(
      'SELECT * FROM $_feedbackTable ORDER BY created_at ASC',
      const <Object?>[],
    );
  }

  /// Inserts or updates a correction without storing the source image.
  Future<void> upsertFeedbackRow(Map<String, Object?> row) async {
    await _connection.runCustom(
      '''
      INSERT INTO $_feedbackTable (
        id, raw_text, suggested_expiry_at, confirmed_expiry_at, barcode,
        confidence, status, created_at, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
      ON CONFLICT(id) DO UPDATE SET
        confirmed_expiry_at = excluded.confirmed_expiry_at,
        confidence = excluded.confidence,
        status = excluded.status,
        updated_at = excluded.updated_at
    ''',
      <Object?>[
        row['id'],
        row['raw_text'],
        row['suggested_expiry_at'],
        row['confirmed_expiry_at'],
        row['barcode'],
        row['confidence'],
        row['status'],
        row['created_at'],
        row['updated_at'],
      ],
    );
    _feedbackChanges.add(null);
  }

  /// Removes a feedback record only after explicit user deletion or successful retention policy.
  Future<void> deleteFeedbackRow(String id) async {
    await _connection.runDelete(
      'DELETE FROM $_feedbackTable WHERE id = ?',
      <Object?>[id],
    );
    _feedbackChanges.add(null);
  }

  Future<void> _createFeedbackTable() {
    return _connection.runCustom('''
      CREATE TABLE IF NOT EXISTS $_feedbackTable (
        id TEXT PRIMARY KEY,
        raw_text TEXT NOT NULL,
        suggested_expiry_at INTEGER,
        confirmed_expiry_at INTEGER NOT NULL,
        barcode TEXT,
        confidence REAL NOT NULL,
        status TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
  }
}
