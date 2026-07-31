import 'dart:async';

import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/inventory/data/models/inventory_item_dto.dart';
import 'package:expiro/features/inventory/data/sync/fake_inventory_sync_gateway.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('replicates inventory changes in a local per-user stream', () async {
    final FakeInventorySyncGateway gateway = FakeInventorySyncGateway();
    final StreamIterator<Result<List<InventoryItemDto>, NetworkFailure>>
    iterator = StreamIterator<Result<List<InventoryItemDto>, NetworkFailure>>(
      gateway.watch(userId: 'user-1'),
    );
    expect(await iterator.moveNext(), isTrue);
    expect(
      iterator.current.fold(
        onSuccess: (List<InventoryItemDto> items) => items,
        onFailure: (_) => null,
      ),
      isEmpty,
    );

    final Future<bool> created = iterator.moveNext();
    await Future<void>.delayed(Duration.zero);
    await gateway.upsert(userId: 'user-1', item: _item());
    expect(await created, isTrue);
    expect(
      iterator.current.fold(
        onSuccess: (List<InventoryItemDto> items) => items.single.id,
        onFailure: (_) => '',
      ),
      'item-1',
    );

    final Future<bool> deleted = iterator.moveNext();
    await Future<void>.delayed(Duration.zero);
    await gateway.delete(userId: 'user-1', itemId: 'item-1');
    expect(await deleted, isTrue);
    expect(
      iterator.current.fold(
        onSuccess: (List<InventoryItemDto> items) => items,
        onFailure: (_) => null,
      ),
      isEmpty,
    );

    await iterator.cancel();
    await gateway.dispose();
  });
}

InventoryItemDto _item() {
  return InventoryItemDto(
    id: 'item-1',
    barcode: '8901234567890',
    productName: 'Cereal',
    expiryAt: DateTime.utc(2027, 8, 31),
    quantity: 1,
    confidence: 0.9,
    requiresConfirmation: false,
    source: 'mobile_scan',
    createdAt: DateTime.utc(2026, 7, 31),
    updatedAt: DateTime.utc(2026, 7, 31),
  );
}
