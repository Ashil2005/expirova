import 'package:expiro/core/database/app_database.dart';
import 'package:expiro/features/inventory/data/local/inventory_local_data_source.dart';
import 'package:expiro/features/inventory/data/models/inventory_item_dto.dart';
import 'package:expiro/features/inventory/data/models/inventory_item_row_mapper.dart';

/// Adapts the shared Drift database into typed inventory rows for repositories.
final class DriftInventoryLocalDataSource implements InventoryLocalDataSource {
  /// Creates the source around the application's locally authoritative database.
  DriftInventoryLocalDataSource(this._database);

  final AppDatabase _database;

  @override
  Future<List<InventoryItemDto>> fetchAll() async {
    final List<Map<String, Object?>> rows = await _database.readInventoryRows();
    return rows.map(InventoryItemRowMapper.fromRow).toList(growable: false);
  }

  @override
  Future<InventoryItemDto?> fetchByBarcode(String barcode) async {
    final Map<String, Object?>? row = await _database.readInventoryRowByBarcode(
      barcode,
    );
    return row == null ? null : InventoryItemRowMapper.fromRow(row);
  }

  @override
  Future<void> softDelete({required String id, required DateTime deletedAt}) {
    return _database.softDeleteInventoryRow(
      id: id,
      deletedAt: deletedAt.toUtc().millisecondsSinceEpoch,
    );
  }

  @override
  Future<void> upsert(InventoryItemDto item) {
    return _database.upsertInventoryRow(InventoryItemRowMapper.toRow(item));
  }

  @override
  Stream<List<InventoryItemDto>> watchAll() async* {
    yield await fetchAll();
    yield* _database.inventoryChanges.asyncMap((void _) => fetchAll());
  }
}
