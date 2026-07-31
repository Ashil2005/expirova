import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/inventory/data/local/inventory_local_data_source.dart';
import 'package:expiro/features/inventory/data/models/inventory_item_dto.dart';
import 'package:expiro/features/inventory/data/repositories/drift_inventory_repository.dart';
import 'package:expiro/features/inventory/domain/inventory_item.dart';
import 'package:expiro/features/inventory/domain/inventory_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

final class MockInventoryLocalDataSource extends Mock
    implements InventoryLocalDataSource {}

void main() {
  late MockInventoryLocalDataSource source;
  late DriftInventoryRepository repository;

  setUpAll(() {
    registerFallbackValue(_dto());
  });

  setUp(() {
    source = MockInventoryLocalDataSource();
    repository = DriftInventoryRepository(source);
  });

  group('DriftInventoryRepository', () {
    test('maps a saved domain item to the local source DTO', () async {
      when(() => source.upsert(any())).thenAnswer((_) async {});
      final Result<void, StorageFailure> result = await repository.save(
        _item(),
      );

      expect(
        result.fold(onSuccess: (_) => true, onFailure: (_) => false),
        isTrue,
      );
      verify(() => source.upsert(any())).called(1);
    });

    test('maps a local persistence exception into StorageFailure', () async {
      when(
        () => source.upsert(any()),
      ).thenThrow(StateError('disk unavailable'));

      final Result<void, StorageFailure> result = await repository.save(
        _item(),
      );

      expect(
        result.fold(
          onSuccess: (_) => '',
          onFailure: (StorageFailure failure) => failure.code,
        ),
        'inventory_save_failed',
      );
    });

    test('maps local rows into the domain stream', () async {
      when(() => source.watchAll()).thenAnswer(
        (_) => Stream<List<InventoryItemDto>>.value(<InventoryItemDto>[_dto()]),
      );

      final Result<List<InventoryItem>, StorageFailure> result =
          await repository.watchAll().first;

      expect(
        result.fold(
          onSuccess: (List<InventoryItem> items) => items.single.productName,
          onFailure: (_) => '',
        ),
        'Yogurt',
      );
    });
  });
}

InventoryItem _item() {
  return InventoryItem(
    id: 'item-1',
    barcode: '123456',
    productName: 'Yogurt',
    expiryAt: DateTime.utc(2027, 1, 1),
    quantity: 1,
    confidence: 0.9,
    requiresConfirmation: false,
    source: InventorySource.mobileScan,
    createdAt: DateTime.utc(2026, 1, 1),
    updatedAt: DateTime.utc(2026, 1, 1),
  );
}

InventoryItemDto _dto() {
  return InventoryItemDto(
    id: 'item-1',
    barcode: '123456',
    productName: 'Yogurt',
    expiryAt: DateTime.utc(2027, 1, 1),
    quantity: 1,
    confidence: 0.9,
    requiresConfirmation: false,
    source: 'mobile_scan',
    createdAt: DateTime.utc(2026, 1, 1),
    updatedAt: DateTime.utc(2026, 1, 1),
  );
}
