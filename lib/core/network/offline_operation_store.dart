import 'package:expiro/core/network/queued_http_request.dart';

/// Stores deferred network side effects independently of any transport implementation.
abstract interface class OfflineOperationStore {
  /// Inserts or updates a request that must survive an offline application restart.
  Future<void> enqueue(QueuedHttpRequest request);

  /// Returns requests whose backoff window has elapsed in FIFO creation order.
  Future<List<QueuedHttpRequest>> readDue(DateTime now);

  /// Replaces a failed request with its next immutable retry state.
  Future<void> reschedule(QueuedHttpRequest request);

  /// Removes a request only after a confirmed remote success.
  Future<void> complete(String id);

  /// Emits whenever queue contents change so replay work can be scheduled efficiently.
  Stream<void> get changes;
}
