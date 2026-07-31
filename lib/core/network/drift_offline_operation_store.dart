import 'package:expiro/core/database/app_database.dart';
import 'package:expiro/core/network/offline_operation_store.dart';
import 'package:expiro/core/network/queued_http_request.dart';

/// Persists deferred HTTP work in Drift so side effects are not lost when offline.
final class DriftOfflineOperationStore implements OfflineOperationStore {
  /// Creates the store around the shared local database authority.
  DriftOfflineOperationStore(this._database);

  final AppDatabase _database;

  @override
  Stream<void> get changes => _database.operationChanges;

  @override
  Future<void> complete(String id) => _database.deleteOperationRow(id);

  @override
  Future<void> enqueue(QueuedHttpRequest request) {
    return _database.upsertOperationRow(request.toDatabaseRow());
  }

  @override
  Future<List<QueuedHttpRequest>> readDue(DateTime now) async {
    final List<Map<String, Object?>> rows = await _database
        .readDueOperationRows(now.toUtc().millisecondsSinceEpoch);
    return rows.map(QueuedHttpRequest.fromDatabaseRow).toList(growable: false);
  }

  @override
  Future<void> reschedule(QueuedHttpRequest request) {
    return _database.upsertOperationRow(request.toDatabaseRow());
  }
}
