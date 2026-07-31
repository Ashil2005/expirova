import '../../validation/domain/validation_disposition.dart';
import 'recognition_input.dart';
import 'recognition_mode.dart';
import 'recognition_result.dart';
import 'recognition_route.dart';
import 'recognition_routing_decision.dart';

/// Encodes the documented dual-path policy so selection stays deterministic and testable.
final class RecognitionStrategy {
  /// Creates a stateless strategy that can be reused for every recognition attempt.
  const RecognitionStrategy();

  /// Chooses the first path using privacy consent, user intent, and current reachability.
  RecognitionRoutingDecision decideInitial({
    required RecognitionInput input,
    required bool isOnline,
  }) {
    if (!input.preferences.allowCloudProcessing) {
      return const RecognitionRoutingDecision(
        route: RecognitionRoute.onDevice,
        reason: 'Cloud processing is disabled by the user.',
      );
    }
    if (!isOnline) {
      return const RecognitionRoutingDecision(
        route: RecognitionRoute.onDevice,
        reason: 'The device is offline, so recognition stays on-device.',
      );
    }
    if (input.preferences.mode == RecognitionMode.cloudPreferred) {
      return const RecognitionRoutingDecision(
        route: RecognitionRoute.cloud,
        reason: 'The user selected quality-first cloud recognition.',
      );
    }
    return const RecognitionRoutingDecision(
      route: RecognitionRoute.onDevice,
      reason:
          'On-device recognition provides the fastest privacy-preserving first pass.',
    );
  }

  /// Determines whether a completed on-device result needs the cloud heavy path.
  bool shouldEscalate({
    required RecognitionInput input,
    required RecognitionResult onDeviceResult,
    required bool isOnline,
  }) {
    if (!input.preferences.allowCloudProcessing ||
        !isOnline ||
        input.preferences.mode == RecognitionMode.onDeviceOnly) {
      return false;
    }
    if (input.preferences.mode == RecognitionMode.cloudPreferred) {
      return true;
    }
    return onDeviceResult.confidence <
            input.preferences.cloudEscalationThreshold ||
        onDeviceResult.validation.disposition !=
            ValidationDisposition.accepted ||
        input.averageQuality < 0.45;
  }
}
