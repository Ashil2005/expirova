import 'dart:async';

import 'package:drift/drift.dart';

/// Owns the local SQLite schema so offline data remains the application authority.
final class AppDatabase {
  /// Creates a database around an already-selected platform connection.
  AppDatabase(this._connection);

  final DatabaseConnection _connection;

  static const String _inventoryTable = 'inventory_items';
  static const String _operationTable = 'offline_operations';
  static const String _preferencesTable = 'user_preferences';
  static const int _schemaVersion = 1;

  final StreamController<void> _inventoryChanges =
      StreamController<void>.broadcast();
  final StreamController<void> _operationChanges =
      StreamController<void>.broadcast();
  bool _initialized = false;

  /// Emits after an inventory mutation so feature streams remain reactive.
  Stream<void> get inventoryChanges => _inventoryChanges.stream;

  /// Emits after an offline-operation mutation so replay work can be scheduled.
  Stream<void> get operationChanges => _operationChanges.stream;

  /// Creates or migrates the durable schema before a data source accesses it.
  Future<void> initialize() async {
    if (_initialized) {
      return;
    }

    await _connection.ensureOpen(const _RawSchemaConnectionUser());
    await _connection.runCustom('PRAGMA foreign_keys = ON');
    await _connection.runCustom('''
      CREATE TABLE IF NOT EXISTS schema_metadata (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        schema_version INTEGER NOT NULL
      )
    ''');
    await _connection.runCustom('''
      INSERT OR IGNORE INTO schema_metadata (id, schema_version)
      VALUES (1, $_schemaVersion)
    ''');
    await _createInventoryTable();
    await _createOfflineOperationTable();
    await _createPreferencesTable();
    _initialized = true;
  }

  /// Reads every active inventory row in a stable expiry-first order.
  Future<List<Map<String, Object?>>> readInventoryRows() {
    return _connection.runSelect('''
      SELECT * FROM $_inventoryTable
      WHERE deleted_at IS NULL
      ORDER BY expiry_at ASC, updated_at DESC
    ''', const <Object?>[]);
  }

  /// Reads an active inventory record by barcode for duplicate-aware scan flows.
  Future<Map<String, Object?>?> readInventoryRowByBarcode(
    String barcode,
  ) async {
    final List<Map<String, Object?>> rows = await _connection.runSelect(
      '''
      SELECT * FROM $_inventoryTable
      WHERE barcode = ? AND deleted_at IS NULL
      ORDER BY updated_at DESC
      LIMIT 1
    ''',
      <Object?>[barcode],
    );
    return rows.isEmpty ? null : rows.first;
  }

  /// Inserts or replaces a locally authoritative inventory record.
  Future<void> upsertInventoryRow(Map<String, Object?> row) async {
    await _connection.runCustom(
      '''
      INSERT INTO $_inventoryTable (
        id, barcode, product_name, brand, batch_number, expiry_at, quantity,
        confidence, requires_confirmation, source, created_at, updated_at,
        deleted_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NULL)
      ON CONFLICT(id) DO UPDATE SET
        barcode = excluded.barcode,
        product_name = excluded.product_name,
        brand = excluded.brand,
        batch_number = excluded.batch_number,
        expiry_at = excluded.expiry_at,
        quantity = excluded.quantity,
        confidence = excluded.confidence,
        requires_confirmation = excluded.requires_confirmation,
        source = excluded.source,
        updated_at = excluded.updated_at,
        deleted_at = NULL
    ''',
      <Object?>[
        row['id'],
        row['barcode'],
        row['product_name'],
        row['brand'],
        row['batch_number'],
        row['expiry_at'],
        row['quantity'],
        row['confidence'],
        row['requires_confirmation'],
        row['source'],
        row['created_at'],
        row['updated_at'],
      ],
    );
    _inventoryChanges.add(null);
  }

  /// Soft-deletes an item so later sync can propagate the deletion safely.
  Future<void> softDeleteInventoryRow({
    required String id,
    required int deletedAt,
  }) async {
    await _connection.runUpdate(
      'UPDATE $_inventoryTable SET deleted_at = ?, updated_at = ? WHERE id = ?',
      <Object?>[deletedAt, deletedAt, id],
    );
    _inventoryChanges.add(null);
  }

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

  /// Removes an operation only after a confirmed remote success.
  Future<void> deleteOperationRow(String id) async {
    await _connection.runDelete(
      'DELETE FROM $_operationTable WHERE id = ?',
      <Object?>[id],
    );
    _operationChanges.add(null);
  }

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

  /// Releases database and stream resources when the Riverpod scope is disposed.
  Future<void> dispose() async {
    await _inventoryChanges.close();
    await _operationChanges.close();
    await _connection.close();
  }

  Future<void> _createInventoryTable() {
    return _connection.runCustom('''
      CREATE TABLE IF NOT EXISTS $_inventoryTable (
        id TEXT PRIMARY KEY,
        barcode TEXT NOT NULL,
        product_name TEXT NOT NULL,
        brand TEXT,
        batch_number TEXT,
        expiry_at INTEGER NOT NULL,
        quantity INTEGER NOT NULL,
        confidence REAL NOT NULL,
        requires_confirmation INTEGER NOT NULL,
        source TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        deleted_at INTEGER
      )
    ''');
  }

  Future<void> _createOfflineOperationTable() {
    return _connection.runCustom('''
      CREATE TABLE IF NOT EXISTS $_operationTable (
        id TEXT PRIMARY KEY,
        method TEXT NOT NULL,
        path TEXT NOT NULL,
        headers_json TEXT NOT NULL,
        body_json TEXT,
        attempt_count INTEGER NOT NULL,
        next_attempt_at INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        last_error TEXT
      )
    ''');
  }

  Future<void> _createPreferencesTable() {
    return _connection.runCustom('''
      CREATE TABLE IF NOT EXISTS $_preferencesTable (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }
}

final class _RawSchemaConnectionUser implements QueryExecutorUser {
  const _RawSchemaConnectionUser();

  @override
  int get schemaVersion => 1;

  @override
  Future<void> beforeOpen(QueryExecutor executor, OpeningDetails details) {
    return Future<void>.value();
  }
}
