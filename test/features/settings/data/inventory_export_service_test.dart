import 'dart:convert';

import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/inventory/domain/inventory_item.dart';
import 'package:expiro/features/inventory/domain/inventory_repository.dart';
import 'package:expiro/features/inventory/domain/inventory_source.dart';
import 'package:expiro/features/settings/data/services/inventory_export_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'exports locally authoritative inventory using portable field names',
    () async {
      final InventoryExportService service = InventoryExportService(
        _InventoryRepository(
          Success<List<InventoryItem>, StorageFailure>(<InventoryItem>[
            _item(),
          ]),
        ),
      );

      final Result<String, StorageFailure> result = await service
          .exportInventoryJson();
      final Map<String, dynamic> exported =
          jsonDecode(
                result.fold(
                  onSuccess: (String value) => value,
                  onFailure: (_) => '{}',
                ),
              )
              as Map<String, dynamic>;

      expect(exported['schema_version'], 1);
      expect(
        (exported['items'] as List<dynamic>).single['product_name'],
        'Cereal',
      );
      expect(
        (exported['items'] as List<dynamic>).single['source'],
        'mobile_scan',
      );
    },
  );

  test('keeps a typed storage failure when inventory cannot be read', () async {
    final InventoryExportService service = InventoryExportService(
      const _InventoryRepository(
        FailureResult<List<InventoryItem>, StorageFailure>(
          StorageFailure(message: 'Unavailable', code: 'inventory_read_failed'),
        ),
      ),
    );

    final result = await service.exportInventoryJson();

    expect(
      result.fold(
        onSuccess: (String _) => '',
        onFailure: (StorageFailure failure) => failure.code,
      ),
      'inventory_read_failed',
    );
  });
}

final class _InventoryRepository implements InventoryRepository {
  const _InventoryRepository(this._snapshot);

  final Result<List<InventoryItem>, StorageFailure> _snapshot;

  @override
  Future<Result<InventoryItem?, StorageFailure>> findByBarcode(
    String barcode,
  ) async {
    return const Success<InventoryItem?, StorageFailure>(null);
  }

  @override
  Future<Result<void, StorageFailure>> remove({
    required String id,
    required DateTime deletedAt,
  }) async {
    return const Success<void, StorageFailure>(null);
  }

  @override
  Future<Result<void, StorageFailure>> save(InventoryItem item) async {
    return const Success<void, StorageFailure>(null);
  }

  @override
  Stream<Result<List<InventoryItem>, StorageFailure>> watchAll() {
    return Stream<Result<List<InventoryItem>, StorageFailure>>.value(_snapshot);
  }
}

InventoryItem _item() {
  return InventoryItem(
    id: 'inventory-1',
    barcode: '8901234567890',
    productName: 'Cereal',
    brand: 'Expiro Foods',
    batchNumber: 'LOT-5',
    expiryAt: DateTime.utc(2027, 8, 31),
    quantity: 2,
    confidence: 0.91,
    requiresConfirmation: false,
    source: InventorySource.mobileScan,
    createdAt: DateTime.utc(2026, 7, 31),
    updatedAt: DateTime.utc(2026, 7, 31),
  );
}
