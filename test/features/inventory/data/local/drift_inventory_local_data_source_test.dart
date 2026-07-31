import 'dart:async';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:expiro/core/database/app_database.dart';
import 'package:expiro/features/inventory/data/local/drift_inventory_local_data_source.dart';
import 'package:expiro/features/inventory/data/models/inventory_item_dto.dart';
import 'package:expiro/features/inventory/data/models/inventory_item_row_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late DriftInventoryLocalDataSource source;

  setUp(() async {
    database = AppDatabase(DatabaseConnection(NativeDatabase.memory()));
    await database.initialize();
    source = DriftInventoryLocalDataSource(database);
  });

  tearDown(() => database.dispose());

  test('maps complete inventory rows without losing persistence fields', () {
    final InventoryItemDto item = _item();

    final Map<String, Object?> row = InventoryItemRowMapper.toRow(item);
    final InventoryItemDto restored = InventoryItemRowMapper.fromRow(row);

    expect(restored.id, item.id);
    expect(restored.brand, item.brand);
    expect(restored.requiresConfirmation, isTrue);
    expect(restored.expiryAt, item.expiryAt);
  });

  test(
    'persists, streams, looks up, and soft-deletes inventory DTOs',
    () async {
      final StreamIterator<List<InventoryItemDto>> iterator = StreamIterator(
        source.watchAll(),
      );
      expect(await iterator.moveNext(), isTrue);
      expect(iterator.current, isEmpty);

      final Future<bool> changed = iterator.moveNext();
      await Future<void>.delayed(Duration.zero);
      await source.upsert(_item());

      expect(await changed, isTrue);
      expect(iterator.current.single.productName, 'Oral rehydration salts');
      expect((await source.fetchAll()).single.id, 'inventory-1');
      expect(
        (await source.fetchByBarcode('8901234567890'))?.batchNumber,
        'LOT-8',
      );
      expect(await source.fetchByBarcode('missing'), isNull);

      await source.softDelete(
        id: 'inventory-1',
        deletedAt: DateTime.utc(2026, 8, 1),
      );

      expect(await source.fetchAll(), isEmpty);
      await iterator.cancel();
    },
  );
}

InventoryItemDto _item() {
  return InventoryItemDto(
    id: 'inventory-1',
    barcode: '8901234567890',
    productName: 'Oral rehydration salts',
    brand: 'Expiro Labs',
    batchNumber: 'LOT-8',
    expiryAt: DateTime.utc(2027, 8, 31),
    quantity: 2,
    confidence: 0.86,
    requiresConfirmation: true,
    source: 'mobile_scan',
    createdAt: DateTime.utc(2026, 7, 31),
    updatedAt: DateTime.utc(2026, 7, 31, 1),
  );
}
