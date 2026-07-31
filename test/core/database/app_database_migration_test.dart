import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:expiro/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'migrates a version-one database without losing existing records',
    () async {
      final DatabaseConnection connection = DatabaseConnection(
        NativeDatabase.memory(),
      );
      await connection.ensureOpen(const _VersionOneConnectionUser());
      await _createVersionOneSchema(connection);
      await _seedVersionOneRows(connection);

      final AppDatabase database = AppDatabase(connection);
      addTearDown(database.dispose);
      await database.initialize();

      final List<Map<String, Object?>> inventory = await database
          .readInventoryRows();
      final List<Map<String, Object?>> operations = await database
          .readDueOperationRows(200);
      expect(inventory.single['id'], 'legacy-item');
      expect(inventory.single['product_name'], 'Legacy Milk');
      expect(operations.single['id'], 'legacy-operation');
      expect(await database.readPreference('offline_mode'), 'true');

      final List<Map<String, Object?>> versionRows = await connection.runSelect(
        'SELECT schema_version FROM schema_metadata WHERE id = 1',
        const <Object?>[],
      );
      expect(versionRows.single['schema_version'], 2);

      final Set<String> migratedTables = (await connection.runSelect(
        '''
      SELECT name FROM sqlite_master
      WHERE type = 'table' AND name IN (
        'expiry_reminders', 'training_feedback', 'scan_stations',
        'station_batch_results'
      )
      ''',
        const <Object?>[],
      )).map((Map<String, Object?> row) => row['name']! as String).toSet();
      expect(
        migratedTables,
        equals(<String>{
          'expiry_reminders',
          'training_feedback',
          'scan_stations',
          'station_batch_results',
        }),
      );
    },
  );
}

Future<void> _createVersionOneSchema(DatabaseConnection connection) async {
  await connection.runCustom('''
    CREATE TABLE schema_metadata (
      id INTEGER PRIMARY KEY CHECK (id = 1),
      schema_version INTEGER NOT NULL
    )
  ''');
  await connection.runCustom(
    'INSERT INTO schema_metadata (id, schema_version) VALUES (1, 1)',
  );
  await connection.runCustom('''
    CREATE TABLE inventory_items (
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
  await connection.runCustom('''
    CREATE TABLE offline_operations (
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
  await connection.runCustom('''
    CREATE TABLE user_preferences (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL
    )
  ''');
}

Future<void> _seedVersionOneRows(DatabaseConnection connection) async {
  await connection.runCustom(
    '''
    INSERT INTO inventory_items (
      id, barcode, product_name, brand, batch_number, expiry_at, quantity,
      confidence, requires_confirmation, source, created_at, updated_at
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
  ''',
    <Object?>[
      'legacy-item',
      '8901234567890',
      'Legacy Milk',
      'Expiro Dairy',
      'LOT-1',
      100,
      2,
      0.85,
      0,
      'mobile_scan',
      10,
      20,
    ],
  );
  await connection.runCustom(
    '''
    INSERT INTO offline_operations (
      id, method, path, headers_json, body_json, attempt_count,
      next_attempt_at, created_at, last_error
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
  ''',
    <Object?>[
      'legacy-operation',
      'POST',
      '/feedback',
      '{}',
      null,
      1,
      100,
      10,
      null,
    ],
  );
  await connection.runCustom(
    'INSERT INTO user_preferences (key, value) VALUES (?, ?)',
    <Object?>['offline_mode', 'true'],
  );
}

final class _VersionOneConnectionUser implements QueryExecutorUser {
  const _VersionOneConnectionUser();

  @override
  int get schemaVersion => 1;

  @override
  Future<void> beforeOpen(QueryExecutor executor, OpeningDetails details) {
    return Future<void>.value();
  }
}
