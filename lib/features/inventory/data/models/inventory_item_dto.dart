import 'package:freezed_annotation/freezed_annotation.dart';

part 'inventory_item_dto.freezed.dart';
part 'inventory_item_dto.g.dart';

/// Serializes inventory across SQLite, Firestore, and mock API boundaries immutably.
@freezed
abstract class InventoryItemDto with _$InventoryItemDto {
  /// Creates a transport-safe inventory representation independent of feature state.
  const factory InventoryItemDto({
    required String id,
    required String barcode,
    required String productName,
    String? brand,
    String? batchNumber,
    required DateTime expiryAt,
    required int quantity,
    required double confidence,
    required bool requiresConfirmation,
    required String source,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _InventoryItemDto;

  /// Rehydrates a DTO from a JSON map received from a remote sync adapter.
  factory InventoryItemDto.fromJson(Map<String, dynamic> json) =>
      _$InventoryItemDtoFromJson(json);
}
