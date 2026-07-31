import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/network/api_client.dart';
import 'package:expiro/core/network/api_request.dart';
import 'package:expiro/core/network/api_response.dart';
import 'package:expiro/core/network/offline_operation_store.dart';
import 'package:expiro/core/network/offline_queue_processor.dart';
import 'package:expiro/core/network/queued_http_request.dart';
import 'package:expiro/core/result/result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OfflineQueueProcessor', () {
    test('completes a queued request after a successful replay', () async {
      final _MemoryOperationStore store = _MemoryOperationStore(
        <QueuedHttpRequest>[_request()],
      );
      final OfflineQueueProcessor processor = OfflineQueueProcessor(
        apiClient: const _SuccessfulApiClient(),
        operationStore: store,
      );

      final Result<int, StorageFailure> result = await processor.replayDue(
        DateTime.utc(2026, 7, 31),
      );

      expect(
        result.fold(onSuccess: (int value) => value, onFailure: (_) => -1),
        1,
      );
      expect(store.completedIds, <String>['op-1']);
    });

    test('reschedules a request after a typed transport failure', () async {
      final _MemoryOperationStore store = _MemoryOperationStore(
        <QueuedHttpRequest>[_request()],
      );
      final OfflineQueueProcessor processor = OfflineQueueProcessor(
        apiClient: const _FailingApiClient(),
        operationStore: store,
      );

      await processor.replayDue(DateTime.utc(2026, 7, 31));

      expect(store.rescheduled.single.attemptCount, 1);
      expect(store.rescheduled.single.lastError, 'Offline');
    });
  });
}

QueuedHttpRequest _request() {
  return QueuedHttpRequest(
    id: 'op-1',
    method: 'POST',
    path: '/feedback',
    headers: const <String, String>{},
    bodyJson: '{"value":1}',
    attemptCount: 0,
    nextAttemptAt: DateTime.utc(2026, 7, 30),
    createdAt: DateTime.utc(2026, 7, 30),
  );
}

final class _SuccessfulApiClient implements ApiClient {
  const _SuccessfulApiClient();

  @override
  Future<Result<ApiResponse, NetworkFailure>> send(ApiRequest request) async {
    return const Success<ApiResponse, NetworkFailure>(
      ApiResponse(
        statusCode: 200,
        data: <String, Object?>{},
        headers: <String, List<String>>{},
      ),
    );
  }
}

final class _FailingApiClient implements ApiClient {
  const _FailingApiClient();

  @override
  Future<Result<ApiResponse, NetworkFailure>> send(ApiRequest request) async {
    return const FailureResult<ApiResponse, NetworkFailure>(
      NetworkFailure(message: 'Offline', isOffline: true, isRetryable: true),
    );
  }
}

final class _MemoryOperationStore implements OfflineOperationStore {
  _MemoryOperationStore(this._due);

  final List<QueuedHttpRequest> _due;
  final List<String> completedIds = <String>[];
  final List<QueuedHttpRequest> rescheduled = <QueuedHttpRequest>[];

  @override
  Stream<void> get changes => const Stream<void>.empty();

  @override
  Future<void> complete(String id) async {
    completedIds.add(id);
  }

  @override
  Future<void> enqueue(QueuedHttpRequest request) async {
    _due.add(request);
  }

  @override
  Future<List<QueuedHttpRequest>> readDue(DateTime now) async => _due;

  @override
  Future<void> reschedule(QueuedHttpRequest request) async {
    rescheduled.add(request);
  }
}
