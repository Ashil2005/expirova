import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/push/push_token_gateway.dart';
import 'package:expiro/core/result/result.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

/// Adapts Firebase Cloud Messaging token events into typed application outcomes.
final class FirebasePushTokenGateway implements PushTokenGateway {
  /// Creates an FCM adapter with injectable messaging access for integration testing.
  FirebasePushTokenGateway(this._messaging);

  final FirebaseMessaging _messaging;

  @override
  Future<Result<String?, NetworkFailure>> requestToken() async {
    try {
      await _messaging.requestPermission();
      return Success<String?, NetworkFailure>(await _messaging.getToken());
    } on FirebaseException catch (error) {
      return FailureResult<String?, NetworkFailure>(_failure(error));
    } on Object {
      return const FailureResult<String?, NetworkFailure>(
        NetworkFailure(
          message: 'Notification registration is temporarily unavailable.',
          code: 'fcm_token_failed',
          isRetryable: true,
        ),
      );
    }
  }

  @override
  Stream<Result<String, NetworkFailure>> get tokenRefreshes async* {
    try {
      await for (final String token in _messaging.onTokenRefresh) {
        yield Success<String, NetworkFailure>(token);
      }
    } on FirebaseException catch (error) {
      yield FailureResult<String, NetworkFailure>(_failure(error));
    } on Object {
      yield const FailureResult<String, NetworkFailure>(
        NetworkFailure(
          message: 'Notification token updates are temporarily unavailable.',
          code: 'fcm_refresh_failed',
          isRetryable: true,
        ),
      );
    }
  }

  NetworkFailure _failure(FirebaseException error) {
    return NetworkFailure(
      message: 'Notification registration is temporarily unavailable.',
      code: error.code,
      isRetryable: true,
    );
  }
}
