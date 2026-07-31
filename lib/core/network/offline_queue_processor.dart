import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/network/api_client.dart';
import 'package:expiro/core/network/api_request.dart';
import 'package:expiro/core/network/api_response.dart';
import 'package:expiro/core/network/offline_operation_store.dart';
import 'package:expiro/core/network/queued_http_request.dart';
import 'package:expiro/core/result/result.dart';

/// Replays durable side effects with bounded backoff after connectivity returns.
final class OfflineQueueProcessor {
  /// Creates a processor around replaceable transport and persistence interfaces.
  OfflineQueueProcessor({
    required ApiClient apiClient,
    required OfflineOperationStore operationStore,
  }) : _apiClient = apiClient,
       _operationStore = operationStore;

  final ApiClient _apiClient;
  final OfflineOperationStore _operationStore;

  /// Replays eligible operations and returns the number confirmed by the backend.
  Future<Result<int, StorageFailure>> replayDue(DateTime now) async {
    try {
      final List<QueuedHttpRequest> requests = await _operationStore.readDue(
        now,
      );
      var completed = 0;
      for (final QueuedHttpRequest request in requests) {
        final Result<Object, NetworkFailure> outcome = await _send(request);
        await outcome.fold(
          onSuccess: (Object _) async {
            await _operationStore.complete(request.id);
            completed += 1;
          },
          onFailure: (NetworkFailure failure) async {
            await _operationStore.reschedule(
              request.copyWith(
                attemptCount: request.attemptCount + 1,
                nextAttemptAt: _nextAttemptAt(now, request.attemptCount),
                lastError: failure.message,
              ),
            );
          },
        );
      }
      return Success<int, StorageFailure>(completed);
    } on Object {
      return const FailureResult<int, StorageFailure>(
        StorageFailure(
          message: 'Queued requests could not be replayed.',
          code: 'offline_replay_failed',
        ),
      );
    }
  }

  Future<Result<Object, NetworkFailure>> _send(
    QueuedHttpRequest request,
  ) async {
    final Result<ApiResponse, NetworkFailure> response = await _apiClient.send(
      ApiRequest(
        method: request.method,
        path: request.path,
        headers: request.headers,
        body: request.decodeBody(),
      ),
    );
    return response.map<Object>((ApiResponse value) => value.data ?? Object());
  }

  DateTime _nextAttemptAt(DateTime now, int completedAttempts) {
    final int exponent = completedAttempts.clamp(0, 10);
    final int seconds = 1 << exponent;
    return now.toUtc().add(Duration(seconds: seconds));
  }
}
