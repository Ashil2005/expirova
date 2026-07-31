import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/inventory/data/models/inventory_item_dto.dart';

/// Defines optional Firestore synchronization without changing the local source of truth.
abstract interface class InventorySyncGateway {
  /// Upserts one local record into the authenticated user's remote sync collection.
  Future<Result<void, NetworkFailure>> upsert({
    required String userId,
    required InventoryItemDto item,
  });

  /// Propagates an already-local deletion to the authenticated user's remote collection.
  Future<Result<void, NetworkFailure>> delete({
    required String userId,
    required String itemId,
  });

  /// Watches remote records for conflict resolution without bypassing local persistence.
  Stream<Result<List<InventoryItemDto>, NetworkFailure>> watch({
    required String userId,
  });
}
