import 'dart:convert';

import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/inventory/domain/inventory_item.dart';
import 'package:expiro/features/inventory/domain/inventory_repository.dart';

/// Produces a user-owned JSON inventory export without coupling settings UI to repository streams.
final class InventoryExportService {
  /// Creates an export service around the locally authoritative inventory repository.
  InventoryExportService(this._repository);

  final InventoryRepository _repository;

  /// Builds a portable JSON document from the current local inventory snapshot.
  Future<Result<String, StorageFailure>> exportInventoryJson() async {
    final Result<List<InventoryItem>, StorageFailure> snapshot =
        await _repository.watchAll().first;
    return snapshot.fold(
      onSuccess: (List<InventoryItem> items) {
        return Success<String, StorageFailure>(
          jsonEncode(<String, Object>{
            'schema_version': 1,
            'exported_at': DateTime.now().toUtc().toIso8601String(),
            'items': items.map(_itemToJson).toList(growable: false),
          }),
        );
      },
      onFailure: (StorageFailure failure) =>
          FailureResult<String, StorageFailure>(failure),
    );
  }

  Map<String, Object?> _itemToJson(InventoryItem item) {
    return <String, Object?>{
      'id': item.id,
      'barcode': item.barcode,
      'product_name': item.productName,
      'brand': item.brand,
      'batch_number': item.batchNumber,
      'expiry_at': item.expiryAt.toIso8601String(),
      'quantity': item.quantity,
      'confidence': item.confidence,
      'requires_confirmation': item.requiresConfirmation,
      'source': item.source.storageValue,
      'created_at': item.createdAt.toIso8601String(),
      'updated_at': item.updatedAt.toIso8601String(),
    };
  }
}
