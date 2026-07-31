import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';

/// Defines FCM token delivery without exposing Firebase Messaging to feature code.
abstract interface class PushTokenGateway {
  /// Requests notification permission when needed and returns the current device token.
  Future<Result<String?, NetworkFailure>> requestToken();

  /// Emits refreshed tokens so the backend can keep its notification destination current.
  Stream<Result<String, NetworkFailure>> get tokenRefreshes;
}
