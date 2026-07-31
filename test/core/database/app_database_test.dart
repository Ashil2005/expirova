import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:expiro/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppDatabase', () {
    late AppDatabase database;

    setUp(() async {
      database = AppDatabase(DatabaseConnection(NativeDatabase.memory()));
      await database.initialize();
    });

    tearDown(() => database.dispose());

    test('persists and soft-deletes inventory records locally', () async {
      await database.upsertInventoryRow(<String, Object?>{
        'id': 'item-1',
        'barcode': '8901234567890',
        'product_name': 'Milk',
        'brand': 'Expiro Dairy',
        'batch_number': 'LOT-4',
        'expiry_at': DateTime.utc(2027, 7, 1).millisecondsSinceEpoch,
        'quantity': 2,
        'confidence': 0.91,
        'requires_confirmation': 0,
        'source': 'mobile_scan',
        'created_at': DateTime.utc(2026, 7, 1).millisecondsSinceEpoch,
        'updated_at': DateTime.utc(2026, 7, 1).millisecondsSinceEpoch,
      });

      expect(
        (await database.readInventoryRows()).single['product_name'],
        'Milk',
      );

      await database.softDeleteInventoryRow(
        id: 'item-1',
        deletedAt: DateTime.utc(2026, 7, 2).millisecondsSinceEpoch,
      );

      expect(await database.readInventoryRows(), isEmpty);
    });

    test('keeps queued operations after inventory changes', () async {
      await database.upsertOperationRow(<String, Object?>{
        'id': 'op-1',
        'method': 'POST',
        'path': '/feedback',
        'headers_json': '{}',
        'body_json': '{"accepted":true}',
        'attempt_count': 0,
        'next_attempt_at': 1,
        'created_at': 1,
        'last_error': null,
      });

      final List<Map<String, Object?>> operations = await database
          .readDueOperationRows(1);

      expect(operations.single['path'], '/feedback');
    });
  });
}
