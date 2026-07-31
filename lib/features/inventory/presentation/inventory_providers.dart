import 'package:expiro/core/di/app_database_provider.dart';
import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/inventory/data/local/drift_inventory_local_data_source.dart';
import 'package:expiro/features/inventory/data/repositories/drift_inventory_repository.dart';
import 'package:expiro/features/inventory/domain/inventory_item.dart';
import 'package:expiro/features/inventory/domain/inventory_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Supplies the local-first inventory repository after its Drift database is ready.
final FutureProvider<InventoryRepository> inventoryRepositoryProvider =
    FutureProvider<InventoryRepository>((Ref ref) async {
      final database = await ref.watch(appDatabaseProvider.future);
      return DriftInventoryRepository(DriftInventoryLocalDataSource(database));
    });

/// Streams local inventory and storage failures without converting them into provider exceptions.
final StreamProvider<Result<List<InventoryItem>, StorageFailure>>
inventoryItemsProvider =
    StreamProvider<Result<List<InventoryItem>, StorageFailure>>((
      Ref ref,
    ) async* {
      final InventoryRepository repository = await ref.watch(
        inventoryRepositoryProvider.future,
      );
      yield* repository.watchAll();
    });
