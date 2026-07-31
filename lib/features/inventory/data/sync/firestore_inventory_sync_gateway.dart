import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/inventory/data/models/inventory_item_dto.dart';
import 'package:expiro/features/inventory/data/sync/inventory_sync_gateway.dart';

/// Adapts Firestore as a synchronization replica instead of primary application storage.
final class FirestoreInventorySyncGateway implements InventorySyncGateway {
  /// Creates a Firestore adapter with injectable client access for emulator tests.
  FirestoreInventorySyncGateway(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Future<Result<void, NetworkFailure>> delete({
    required String userId,
    required String itemId,
  }) async {
    try {
      await _itemsFor(userId).doc(itemId).delete();
      return const Success<void, NetworkFailure>(null);
    } on FirebaseException catch (error) {
      return FailureResult<void, NetworkFailure>(_failure(error));
    } on Object {
      return _unexpectedVoidFailure();
    }
  }

  @override
  Future<Result<void, NetworkFailure>> upsert({
    required String userId,
    required InventoryItemDto item,
  }) async {
    try {
      await _itemsFor(userId).doc(item.id).set(item.toJson());
      return const Success<void, NetworkFailure>(null);
    } on FirebaseException catch (error) {
      return FailureResult<void, NetworkFailure>(_failure(error));
    } on Object {
      return _unexpectedVoidFailure();
    }
  }

  @override
  Stream<Result<List<InventoryItemDto>, NetworkFailure>> watch({
    required String userId,
  }) async* {
    try {
      await for (final QuerySnapshot<Map<String, dynamic>> snapshot
          in _itemsFor(userId).snapshots()) {
        yield Success<List<InventoryItemDto>, NetworkFailure>(
          snapshot.docs
              .map(
                (QueryDocumentSnapshot<Map<String, dynamic>> document) =>
                    InventoryItemDto.fromJson(document.data()),
              )
              .toList(growable: false),
        );
      }
    } on FirebaseException catch (error) {
      yield FailureResult<List<InventoryItemDto>, NetworkFailure>(
        _failure(error),
      );
    } on Object {
      yield const FailureResult<List<InventoryItemDto>, NetworkFailure>(
        NetworkFailure(
          message: 'Inventory synchronization is temporarily unavailable.',
          code: 'firestore_watch_failed',
          isRetryable: true,
        ),
      );
    }
  }

  CollectionReference<Map<String, dynamic>> _itemsFor(String userId) {
    return _firestore.collection('users').doc(userId).collection('inventory');
  }

  NetworkFailure _failure(FirebaseException error) {
    return NetworkFailure(
      message: 'Inventory synchronization could not be completed.',
      code: error.code,
      isRetryable: true,
    );
  }

  FailureResult<void, NetworkFailure> _unexpectedVoidFailure() {
    return const FailureResult<void, NetworkFailure>(
      NetworkFailure(
        message: 'Inventory synchronization could not be completed.',
        code: 'firestore_sync_failed',
        isRetryable: true,
      ),
    );
  }
}
