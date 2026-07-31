import '../../../core/errors/failure.dart';
import '../../../core/result/result.dart';
import 'inventory_item.dart';

/// Defines inventory mutations around locally authoritative records and typed failures.
abstract interface class InventoryRepository {
  /// Watches locally stored inventory so UI remains usable without network access.
  Stream<Result<List<InventoryItem>, StorageFailure>> watchAll();

  /// Looks up the most recently updated active item for a scanned barcode.
  Future<Result<InventoryItem?, StorageFailure>> findByBarcode(String barcode);

  /// Inserts or updates a record before any optional remote synchronization occurs.
  Future<Result<void, StorageFailure>> save(InventoryItem item);

  /// Soft-deletes an item so a later sync can reconcile the same user decision remotely.
  Future<Result<void, StorageFailure>> remove({
    required String id,
    required DateTime deletedAt,
  });
}
