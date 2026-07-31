import 'dart:async';

import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/inventory/data/models/inventory_item_dto.dart';
import 'package:expiro/features/inventory/data/sync/inventory_sync_gateway.dart';

/// Provides an in-memory Firestore substitute for local development and widget tests.
final class FakeInventorySyncGateway implements InventorySyncGateway {
  /// Creates a working fake with no initial remote records.
  FakeInventorySyncGateway();

  final Map<String, Map<String, InventoryItemDto>> _records =
      <String, Map<String, InventoryItemDto>>{};
  final Map<
    String,
    StreamController<Result<List<InventoryItemDto>, NetworkFailure>>
  >
  _changes =
      <
        String,
        StreamController<Result<List<InventoryItemDto>, NetworkFailure>>
      >{};

  @override
  Future<Result<void, NetworkFailure>> delete({
    required String userId,
    required String itemId,
  }) async {
    _records
        .putIfAbsent(userId, () => <String, InventoryItemDto>{})
        .remove(itemId);
    _emit(userId);
    return const Success<void, NetworkFailure>(null);
  }

  @override
  Future<Result<void, NetworkFailure>> upsert({
    required String userId,
    required InventoryItemDto item,
  }) async {
    _records.putIfAbsent(userId, () => <String, InventoryItemDto>{})[item.id] =
        item;
    _emit(userId);
    return const Success<void, NetworkFailure>(null);
  }

  @override
  Stream<Result<List<InventoryItemDto>, NetworkFailure>> watch({
    required String userId,
  }) async* {
    yield Success<List<InventoryItemDto>, NetworkFailure>(_itemsFor(userId));
    yield* _controllerFor(userId).stream;
  }

  /// Closes all development streams when the composition scope is disposed.
  Future<void> dispose() async {
    for (final StreamController<Result<List<InventoryItemDto>, NetworkFailure>>
        controller
        in _changes.values) {
      await controller.close();
    }
    _changes.clear();
  }

  void _emit(String userId) {
    _controllerFor(
      userId,
    ).add(Success<List<InventoryItemDto>, NetworkFailure>(_itemsFor(userId)));
  }

  StreamController<Result<List<InventoryItemDto>, NetworkFailure>>
  _controllerFor(String userId) {
    return _changes.putIfAbsent(
      userId,
      () =>
          StreamController<
            Result<List<InventoryItemDto>, NetworkFailure>
          >.broadcast(),
    );
  }

  List<InventoryItemDto> _itemsFor(String userId) {
    return List<InventoryItemDto>.unmodifiable(
      _records.putIfAbsent(userId, () => <String, InventoryItemDto>{}).values,
    );
  }
}
