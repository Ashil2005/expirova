import 'package:expiro/features/inventory/data/models/inventory_item_dto.dart';
import 'package:expiro/features/inventory/domain/inventory_item.dart';
import 'package:expiro/features/inventory/domain/inventory_source.dart';

/// Maps data-transfer inventory values at the boundary so domain remains package-free.
final class InventoryItemMapper {
  /// Prevents instantiation because all boundary mappings are stateless.
  const InventoryItemMapper._();

  /// Converts a DTO into a pure-Dart domain entity consumed by feature logic.
  static InventoryItem toDomain(InventoryItemDto dto) {
    return InventoryItem(
      id: dto.id,
      barcode: dto.barcode,
      productName: dto.productName,
      brand: dto.brand,
      batchNumber: dto.batchNumber,
      expiryAt: dto.expiryAt,
      quantity: dto.quantity,
      confidence: dto.confidence,
      requiresConfirmation: dto.requiresConfirmation,
      source: InventorySource.fromStorageValue(dto.source),
      createdAt: dto.createdAt,
      updatedAt: dto.updatedAt,
    );
  }

  /// Converts a domain entity into a serializable DTO without exposing its internals.
  static InventoryItemDto toDto(InventoryItem item) {
    return InventoryItemDto(
      id: item.id,
      barcode: item.barcode,
      productName: item.productName,
      brand: item.brand,
      batchNumber: item.batchNumber,
      expiryAt: item.expiryAt,
      quantity: item.quantity,
      confidence: item.confidence,
      requiresConfirmation: item.requiresConfirmation,
      source: item.source.storageValue,
      createdAt: item.createdAt,
      updatedAt: item.updatedAt,
    );
  }
}
