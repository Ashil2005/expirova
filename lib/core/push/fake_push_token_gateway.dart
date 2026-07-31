import 'dart:async';

import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/push/push_token_gateway.dart';
import 'package:expiro/core/result/result.dart';

/// Provides a deterministic device-token source when Firebase is not configured locally.
final class FakePushTokenGateway implements PushTokenGateway {
  /// Creates a fake whose token is stable enough for mock backend fixture development.
  FakePushTokenGateway({String token = 'fcm-local-demo-token'})
    : _token = token;

  final StreamController<Result<String, NetworkFailure>> _refreshes =
      StreamController<Result<String, NetworkFailure>>.broadcast();
  String _token;

  @override
  Future<Result<String?, NetworkFailure>> requestToken() async {
    return Success<String?, NetworkFailure>(_token);
  }

  @override
  Stream<Result<String, NetworkFailure>> get tokenRefreshes =>
      _refreshes.stream;

  /// Emits a replacement token to exercise backend registration and retry flows.
  void refresh(String token) {
    _token = token;
    _refreshes.add(Success<String, NetworkFailure>(token));
  }

  /// Closes resources held by this local fake after its provider scope is disposed.
  Future<void> dispose() => _refreshes.close();
}
