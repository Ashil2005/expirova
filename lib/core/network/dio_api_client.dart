import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/network/access_token_interceptor.dart';
import 'package:expiro/core/network/access_token_store.dart';
import 'package:expiro/core/network/api_client.dart';
import 'package:expiro/core/network/api_request.dart';
import 'package:expiro/core/network/api_response.dart';
import 'package:expiro/core/network/exponential_retry_interceptor.dart';
import 'package:expiro/core/network/network_connectivity.dart';
import 'package:expiro/core/network/network_log_sink.dart';
import 'package:expiro/core/network/network_logging_interceptor.dart';
import 'package:expiro/core/network/offline_operation_store.dart';
import 'package:expiro/core/network/offline_queue_interceptor.dart';
import 'package:expiro/core/network/queued_http_request.dart';
import 'package:expiro/core/result/result.dart';

/// Maps Dio transport behavior into the app's typed, exception-free network boundary.
final class DioApiClient implements ApiClient {
  /// Creates a configured Dio client with all required cross-cutting interceptors.
  factory DioApiClient.create({
    required Uri baseUri,
    required AccessTokenStore tokenStore,
    required NetworkConnectivity connectivity,
    required OfflineOperationStore operationStore,
    required bool enableLogging,
    NetworkLogSink? logSink,
  }) {
    final Dio dio = Dio(
      BaseOptions(
        baseUrl: baseUri.toString(),
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
      ),
    );
    dio.interceptors.addAll(<Interceptor>[
      AccessTokenInterceptor(tokenStore),
      OfflineQueueInterceptor(
        connectivity: connectivity,
        operationStore: operationStore,
      ),
      ExponentialRetryInterceptor(
        retry: (RequestOptions options) => dio.fetch<dynamic>(options),
      ),
      if (enableLogging && logSink != null) NetworkLoggingInterceptor(logSink),
    ]);
    return DioApiClient._(
      dio: dio,
      connectivity: connectivity,
      operationStore: operationStore,
    );
  }

  DioApiClient._({
    required Dio dio,
    required NetworkConnectivity connectivity,
    required OfflineOperationStore operationStore,
  }) : _dio = dio,
       _connectivity = connectivity,
       _operationStore = operationStore;

  final Dio _dio;
  final NetworkConnectivity _connectivity;
  final OfflineOperationStore _operationStore;

  @override
  Future<Result<ApiResponse, NetworkFailure>> send(ApiRequest request) async {
    try {
      if (request.queueWhenOffline && !await _isOnline()) {
        final NetworkFailure? queueFailure = await _queue(request);
        return FailureResult<ApiResponse, NetworkFailure>(
          queueFailure ??
              const NetworkFailure(
                message: 'Saved for retry when the device is online.',
                code: 'offline_queued',
                isOffline: true,
                isRetryable: true,
              ),
        );
      }

      final Response<dynamic> response = await _dio.request<dynamic>(
        request.path,
        data: request.body,
        options: Options(
          method: request.method,
          headers: request.headers,
          extra: <String, dynamic>{
            OfflineQueueInterceptor.queueWhenOfflineKey:
                request.queueWhenOffline,
          },
        ),
      );
      return Success<ApiResponse, NetworkFailure>(
        ApiResponse(
          statusCode: response.statusCode ?? 0,
          data: response.data,
          headers: Map<String, List<String>>.unmodifiable(response.headers.map),
        ),
      );
    } on DioException catch (error) {
      return FailureResult<ApiResponse, NetworkFailure>(_mapDioFailure(error));
    } on Object {
      return const FailureResult<ApiResponse, NetworkFailure>(
        NetworkFailure(
          message: 'The request could not be completed.',
          code: 'network_unexpected',
          isRetryable: true,
        ),
      );
    }
  }

  Future<bool> _isOnline() async {
    try {
      return await _connectivity.isOnline;
    } on Object {
      return true;
    }
  }

  Future<NetworkFailure?> _queue(ApiRequest request) async {
    try {
      final String? bodyJson = request.body == null
          ? null
          : jsonEncode(request.body);
      final DateTime now = DateTime.now().toUtc();
      await _operationStore.enqueue(
        QueuedHttpRequest(
          id: 'offline-${now.microsecondsSinceEpoch}',
          method: request.method.toUpperCase(),
          path: request.path,
          headers: request.headers,
          bodyJson: bodyJson,
          attemptCount: 0,
          nextAttemptAt: now,
          createdAt: now,
        ),
      );
      return null;
    } on Object {
      return const NetworkFailure(
        message: 'The offline request could not be saved.',
        code: 'offline_queue_failed',
        isOffline: true,
      );
    }
  }

  NetworkFailure _mapDioFailure(DioException error) {
    final bool offline = switch (error.type) {
      DioExceptionType.connectionError ||
      DioExceptionType.connectionTimeout => true,
      _ => false,
    };
    final bool retryable =
        offline ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        (error.response?.statusCode ?? 0) >= 500;
    return NetworkFailure(
      message: _messageFor(error),
      code: error.type.name,
      isOffline: offline,
      isRetryable: retryable,
    );
  }

  String _messageFor(DioException error) {
    return switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => 'The server took too long to respond.',
      DioExceptionType.connectionError => 'No network connection is available.',
      DioExceptionType.badResponse => 'The server rejected the request.',
      DioExceptionType.cancel => 'The request was cancelled.',
      _ => 'The network request failed.',
    };
  }
}
