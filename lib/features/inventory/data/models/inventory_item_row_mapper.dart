import 'package:expiro/features/inventory/data/models/inventory_item_dto.dart';

/// Converts raw, isolated Drift rows without permitting row maps into repositories.
final class InventoryItemRowMapper {
  /// Prevents instantiation because mapping is stateless and deterministic.
  const InventoryItemRowMapper._();

  /// Rehydrates a DTO from the database row format owned by AppDatabase.
  static InventoryItemDto fromRow(Map<String, Object?> row) {
    return InventoryItemDto(
      id: row['id']! as String,
      barcode: row['barcode']! as String,
      productName: row['product_name']! as String,
      brand: row['brand'] as String?,
      batchNumber: row['batch_number'] as String?,
      expiryAt: DateTime.fromMillisecondsSinceEpoch(
        row['expiry_at']! as int,
        isUtc: true,
      ),
      quantity: row['quantity']! as int,
      confidence: (row['confidence']! as num).toDouble(),
      requiresConfirmation: (row['requires_confirmation']! as int) == 1,
      source: row['source']! as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row['created_at']! as int,
        isUtc: true,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        row['updated_at']! as int,
        isUtc: true,
      ),
    );
  }

  /// Converts a DTO into the row map expected by the local database boundary.
  static Map<String, Object?> toRow(InventoryItemDto dto) {
    return <String, Object?>{
      'id': dto.id,
      'barcode': dto.barcode,
      'product_name': dto.productName,
      'brand': dto.brand,
      'batch_number': dto.batchNumber,
      'expiry_at': dto.expiryAt.toUtc().millisecondsSinceEpoch,
      'quantity': dto.quantity,
      'confidence': dto.confidence,
      'requires_confirmation': dto.requiresConfirmation ? 1 : 0,
      'source': dto.source,
      'created_at': dto.createdAt.toUtc().millisecondsSinceEpoch,
      'updated_at': dto.updatedAt.toUtc().millisecondsSinceEpoch,
    };
  }
}
