// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'inventory_item_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_InventoryItemDto _$InventoryItemDtoFromJson(Map<String, dynamic> json) =>
    _InventoryItemDto(
      id: json['id'] as String,
      barcode: json['barcode'] as String,
      productName: json['productName'] as String,
      brand: json['brand'] as String?,
      batchNumber: json['batchNumber'] as String?,
      expiryAt: DateTime.parse(json['expiryAt'] as String),
      quantity: (json['quantity'] as num).toInt(),
      confidence: (json['confidence'] as num).toDouble(),
      requiresConfirmation: json['requiresConfirmation'] as bool,
      source: json['source'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$InventoryItemDtoToJson(_InventoryItemDto instance) =>
    <String, dynamic>{
      'id': instance.id,
      'barcode': instance.barcode,
      'productName': instance.productName,
      'brand': instance.brand,
      'batchNumber': instance.batchNumber,
      'expiryAt': instance.expiryAt.toIso8601String(),
      'quantity': instance.quantity,
      'confidence': instance.confidence,
      'requiresConfirmation': instance.requiresConfirmation,
      'source': instance.source,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };
