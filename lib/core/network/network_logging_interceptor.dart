import 'package:dio/dio.dart';
import 'package:expiro/core/network/network_log_sink.dart';

/// Produces sanitized request diagnostics only when the selected flavor enables them.
final class NetworkLoggingInterceptor extends Interceptor {
  /// Creates an interceptor that delegates output to a replaceable diagnostic sink.
  NetworkLoggingInterceptor(this._sink);

  final NetworkLogSink _sink;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _sink.log(
      '${err.requestOptions.method} ${err.requestOptions.path} '
      'failed with ${err.type.name}',
    );
    handler.next(err);
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    _sink.log('${options.method} ${options.path}');
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    _sink.log(
      '${response.requestOptions.method} ${response.requestOptions.path} '
      'returned ${response.statusCode}',
    );
    handler.next(response);
  }
}
