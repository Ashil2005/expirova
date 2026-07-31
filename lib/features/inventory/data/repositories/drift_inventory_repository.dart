import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/inventory/data/local/inventory_local_data_source.dart';
import 'package:expiro/features/inventory/data/models/inventory_item_mapper.dart';
import 'package:expiro/features/inventory/domain/inventory_item.dart';
import 'package:expiro/features/inventory/domain/inventory_repository.dart';

/// Implements the inventory contract over local Drift data without leaking exceptions.
final class DriftInventoryRepository implements InventoryRepository {
  /// Creates a repository with a replaceable local source for focused unit tests.
  DriftInventoryRepository(this._localDataSource);

  final InventoryLocalDataSource _localDataSource;

  @override
  Future<Result<InventoryItem?, StorageFailure>> findByBarcode(
    String barcode,
  ) async {
    try {
      final item = await _localDataSource.fetchByBarcode(barcode);
      return Success<InventoryItem?, StorageFailure>(
        item == null ? null : InventoryItemMapper.toDomain(item),
      );
    } on Object {
      return const FailureResult<InventoryItem?, StorageFailure>(
        StorageFailure(
          message: 'The matching inventory item could not be loaded.',
          code: 'inventory_lookup_failed',
        ),
      );
    }
  }

  @override
  Future<Result<void, StorageFailure>> remove({
    required String id,
    required DateTime deletedAt,
  }) async {
    try {
      await _localDataSource.softDelete(id: id, deletedAt: deletedAt);
      return const Success<void, StorageFailure>(null);
    } on Object {
      return const FailureResult<void, StorageFailure>(
        StorageFailure(
          message: 'The inventory item could not be removed.',
          code: 'inventory_remove_failed',
        ),
      );
    }
  }

  @override
  Future<Result<void, StorageFailure>> save(InventoryItem item) async {
    try {
      await _localDataSource.upsert(InventoryItemMapper.toDto(item));
      return const Success<void, StorageFailure>(null);
    } on Object {
      return const FailureResult<void, StorageFailure>(
        StorageFailure(
          message: 'The inventory item could not be saved.',
          code: 'inventory_save_failed',
        ),
      );
    }
  }

  @override
  Stream<Result<List<InventoryItem>, StorageFailure>> watchAll() async* {
    try {
      await for (final items in _localDataSource.watchAll()) {
        yield Success<List<InventoryItem>, StorageFailure>(
          items.map(InventoryItemMapper.toDomain).toList(growable: false),
        );
      }
    } on Object {
      yield const FailureResult<List<InventoryItem>, StorageFailure>(
        StorageFailure(
          message: 'Inventory updates are temporarily unavailable.',
          code: 'inventory_watch_failed',
        ),
      );
    }
  }
}
