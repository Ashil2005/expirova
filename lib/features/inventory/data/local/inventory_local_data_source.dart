import 'package:expiro/features/inventory/data/models/inventory_item_dto.dart';

/// Defines the typed local inventory API that repositories can mock independently.
abstract interface class InventoryLocalDataSource {
  /// Loads active inventory records in the durable ordering selected by the local store.
  Future<List<InventoryItemDto>> fetchAll();

  /// Emits active inventory whenever the local source of truth changes.
  Stream<List<InventoryItemDto>> watchAll();

  /// Finds the most recently updated active record for a barcode.
  Future<InventoryItemDto?> fetchByBarcode(String barcode);

  /// Inserts or replaces a local record before remote sync occurs.
  Future<void> upsert(InventoryItemDto item);

  /// Marks a record deleted locally while preserving it for a sync tombstone.
  Future<void> softDelete({required String id, required DateTime deletedAt});
}
