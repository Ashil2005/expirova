import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:expiro/core/network/network_connectivity.dart';
import 'package:expiro/core/network/offline_operation_store.dart';
import 'package:expiro/core/network/queued_http_request.dart';

/// Saves eligible requests after a confirmed offline transport failure.
final class OfflineQueueInterceptor extends Interceptor {
  /// Creates an interceptor that persists only explicitly queueable JSON requests.
  OfflineQueueInterceptor({
    required NetworkConnectivity connectivity,
    required OfflineOperationStore operationStore,
  }) : _connectivity = connectivity,
       _operationStore = operationStore;

  /// Marks Dio options whose JSON side effect may be persisted while offline.
  static const String queueWhenOfflineKey = 'queueWhenOffline';
  final NetworkConnectivity _connectivity;
  final OfflineOperationStore _operationStore;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (_isQueueable(err.requestOptions) && !await _isOnline()) {
      await _enqueueIfSerializable(err.requestOptions);
    }
    handler.next(err);
  }

  bool _isQueueable(RequestOptions options) {
    final Object? shouldQueue = options.extra[queueWhenOfflineKey];
    return shouldQueue == true && options.method.toUpperCase() != 'GET';
  }

  Future<bool> _isOnline() async {
    try {
      return await _connectivity.isOnline;
    } on Object {
      return true;
    }
  }

  Future<void> _enqueueIfSerializable(RequestOptions options) async {
    try {
      final Object? data = options.data;
      final String? bodyJson = data == null ? null : jsonEncode(data);
      final DateTime now = DateTime.now().toUtc();
      final Map<String, String> headers = _safeHeaders(options.headers);
      final QueuedHttpRequest request = QueuedHttpRequest(
        id: 'offline-${now.microsecondsSinceEpoch}',
        method: options.method.toUpperCase(),
        path: options.path,
        headers: headers,
        bodyJson: bodyJson,
        attemptCount: 0,
        nextAttemptAt: now,
        createdAt: now,
      );
      await _operationStore.enqueue(request);
    } on Object {
      options.extra['offlineQueueSerializationFailed'] = true;
    }
  }

  Map<String, String> _safeHeaders(Map<String, dynamic> source) {
    final Map<String, String> headers = <String, String>{};
    source.forEach((String key, dynamic value) {
      final String normalized = key.toLowerCase();
      if (normalized == 'authorization' || normalized == 'cookie') {
        return;
      }
      if (value is String) {
        headers[key] = value;
      }
    });
    return headers;
  }
}
