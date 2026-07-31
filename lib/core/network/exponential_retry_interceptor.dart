import 'dart:async';

import 'package:dio/dio.dart';

/// Retries transient transport failures with bounded exponential backoff.
final class ExponentialRetryInterceptor extends Interceptor {
  /// Creates a retry policy whose actual fetch function can be supplied by Dio's owner.
  ExponentialRetryInterceptor({
    required Future<Response<dynamic>> Function(RequestOptions options) retry,
    this.maxRetries = 3,
    this.baseDelay = const Duration(milliseconds: 250),
  }) : _retry = retry;

  static const String _attemptKey = 'expiro_retry_attempt';
  final Future<Response<dynamic>> Function(RequestOptions options) _retry;

  /// Caps repeated attempts so unavailable backends do not block the UI indefinitely.
  final int maxRetries;

  /// Defines the first retry delay before it doubles per attempt.
  final Duration baseDelay;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final RequestOptions options = err.requestOptions;
    final int attempt = options.extra[_attemptKey] as int? ?? 0;
    if (!_isRetryable(err) || attempt >= maxRetries) {
      handler.next(err);
      return;
    }

    options.extra[_attemptKey] = attempt + 1;
    await Future<void>.delayed(_delayFor(attempt));
    try {
      final Response<dynamic> response = await _retry(options);
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    } on Object {
      handler.next(err);
    }
  }

  Duration _delayFor(int attempt) {
    final int multiplier = 1 << attempt;
    return Duration(milliseconds: baseDelay.inMilliseconds * multiplier);
  }

  bool _isRetryable(DioException error) {
    return switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.connectionError => true,
      DioExceptionType.badResponse => (error.response?.statusCode ?? 0) >= 500,
      _ => false,
    };
  }
}
