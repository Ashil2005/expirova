import 'dart:async';

import 'package:drift/drift.dart';

part 'app_database_feedback.dart';
part 'app_database_inventory.dart';
part 'app_database_iot.dart';
part 'app_database_operations.dart';
part 'app_database_preferences.dart';
part 'app_database_reminders.dart';

/// Owns the local SQLite schema so offline data remains the application authority.
final class AppDatabase {
  /// Creates a database around an already-selected platform connection.
  AppDatabase(this._connection);

  final DatabaseConnection _connection;

  final String _inventoryTable = 'inventory_items';
  final String _operationTable = 'offline_operations';
  final String _preferencesTable = 'user_preferences';
  final String _reminderTable = 'expiry_reminders';
  final String _feedbackTable = 'training_feedback';
  final String _stationTable = 'scan_stations';
  final String _stationResultTable = 'station_batch_results';
  static const int _schemaVersion = 2;

  final StreamController<void> _inventoryChanges =
      StreamController<void>.broadcast();
  final StreamController<void> _operationChanges =
      StreamController<void>.broadcast();
  final StreamController<void> _reminderChanges =
      StreamController<void>.broadcast();
  final StreamController<void> _feedbackChanges =
      StreamController<void>.broadcast();
  final StreamController<void> _stationChanges =
      StreamController<void>.broadcast();
  bool _initialized = false;

  /// Emits after an inventory mutation so feature streams remain reactive.
  Stream<void> get inventoryChanges => _inventoryChanges.stream;

  /// Emits after an offline-operation mutation so replay work can be scheduled.
  Stream<void> get operationChanges => _operationChanges.stream;

  /// Emits after a reminder mutation so scheduled work and UI remain aligned.
  Stream<void> get reminderChanges => _reminderChanges.stream;

  /// Emits after feedback changes so correction upload state remains visible offline.
  Stream<void> get feedbackChanges => _feedbackChanges.stream;

  /// Emits after station metadata or batch-results changes for live status screens.
  Stream<void> get stationChanges => _stationChanges.stream;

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
    await _connection.runCustom(
      'UPDATE schema_metadata SET schema_version = $_schemaVersion WHERE id = 1',
    );
    await _createInventoryTable();
    await _createOfflineOperationTable();
    await _createPreferencesTable();
    await _createRemindersTable();
    await _createFeedbackTable();
    await _createStationTables();
    _initialized = true;
  }

  /// Releases database and stream resources when the Riverpod scope is disposed.
  Future<void> dispose() async {
    await _inventoryChanges.close();
    await _operationChanges.close();
    await _reminderChanges.close();
    await _feedbackChanges.close();
    await _stationChanges.close();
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
  int get schemaVersion => AppDatabase._schemaVersion;

  @override
  Future<void> beforeOpen(QueryExecutor executor, OpeningDetails details) {
    return Future<void>.value();
  }
}
