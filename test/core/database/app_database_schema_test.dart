import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:expiro/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppDatabase schema contract', () {
    late DatabaseConnection connection;
    late AppDatabase database;

    setUp(() async {
      connection = DatabaseConnection(NativeDatabase.memory());
      database = AppDatabase(connection);
      await database.initialize();
    });

    tearDown(() => database.dispose());

    test(
      'matches every raw-SQL table name, column name, and column type',
      () async {
        final Set<String> tables = (await connection.runSelect(
          '''
        SELECT name FROM sqlite_master
        WHERE type = 'table' AND name NOT LIKE 'sqlite_%'
        ORDER BY name ASC
        ''',
          const <Object?>[],
        )).map((Map<String, Object?> row) => row['name']! as String).toSet();

        expect(tables, equals(_expectedSchema.keys.toSet()));
        for (final MapEntry<String, Map<String, String>> table
            in _expectedSchema.entries) {
          expect(await _columnsFor(connection, table.key), equals(table.value));
        }
      },
    );
  });
}

Future<Map<String, String>> _columnsFor(
  DatabaseConnection connection,
  String tableName,
) async {
  final List<Map<String, Object?>> rows = await connection.runSelect(
    'PRAGMA table_info($tableName)',
    const <Object?>[],
  );
  return <String, String>{
    for (final Map<String, Object?> row in rows)
      row['name']! as String: row['type']! as String,
  };
}

const Map<String, Map<String, String>> _expectedSchema =
    <String, Map<String, String>>{
      'schema_metadata': <String, String>{
        'id': 'INTEGER',
        'schema_version': 'INTEGER',
      },
      'inventory_items': <String, String>{
        'id': 'TEXT',
        'barcode': 'TEXT',
        'product_name': 'TEXT',
        'brand': 'TEXT',
        'batch_number': 'TEXT',
        'expiry_at': 'INTEGER',
        'quantity': 'INTEGER',
        'confidence': 'REAL',
        'requires_confirmation': 'INTEGER',
        'source': 'TEXT',
        'created_at': 'INTEGER',
        'updated_at': 'INTEGER',
        'deleted_at': 'INTEGER',
      },
      'offline_operations': <String, String>{
        'id': 'TEXT',
        'method': 'TEXT',
        'path': 'TEXT',
        'headers_json': 'TEXT',
        'body_json': 'TEXT',
        'attempt_count': 'INTEGER',
        'next_attempt_at': 'INTEGER',
        'created_at': 'INTEGER',
        'last_error': 'TEXT',
      },
      'user_preferences': <String, String>{'key': 'TEXT', 'value': 'TEXT'},
      'expiry_reminders': <String, String>{
        'id': 'TEXT',
        'inventory_id': 'TEXT',
        'product_name': 'TEXT',
        'expiry_at': 'INTEGER',
        'remind_at': 'INTEGER',
        'snoozed_until': 'INTEGER',
        'is_active': 'INTEGER',
        'created_at': 'INTEGER',
        'updated_at': 'INTEGER',
      },
      'training_feedback': <String, String>{
        'id': 'TEXT',
        'raw_text': 'TEXT',
        'suggested_expiry_at': 'INTEGER',
        'confirmed_expiry_at': 'INTEGER',
        'barcode': 'TEXT',
        'confidence': 'REAL',
        'status': 'TEXT',
        'created_at': 'INTEGER',
        'updated_at': 'INTEGER',
      },
      'scan_stations': <String, String>{
        'id': 'TEXT',
        'display_name': 'TEXT',
        'endpoint': 'TEXT',
        'mac_address': 'TEXT',
        'status': 'TEXT',
        'last_seen_at': 'INTEGER',
        'paired_at': 'INTEGER',
        'updated_at': 'INTEGER',
      },
      'station_batch_results': <String, String>{
        'id': 'TEXT',
        'station_id': 'TEXT',
        'barcode': 'TEXT',
        'product_name': 'TEXT',
        'expiry_at': 'INTEGER',
        'confidence': 'REAL',
        'received_at': 'INTEGER',
      },
    };
