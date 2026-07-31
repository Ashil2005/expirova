import 'package:dio/dio.dart';
import 'package:expiro/core/network/access_token_store.dart';

/// Adds an available bearer token at the transport edge rather than in repositories.
final class AccessTokenInterceptor extends Interceptor {
  /// Creates the interceptor with replaceable secure token storage.
  AccessTokenInterceptor(this._tokenStore);

  final AccessTokenStore _tokenStore;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final String? token = await _readToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  Future<String?> _readToken() async {
    try {
      return await _tokenStore.read();
    } on Object {
      return null;
    }
  }
}
