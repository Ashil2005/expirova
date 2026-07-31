import 'recognition_route.dart';

/// Explains a routing choice so users and telemetry can distinguish policy from failures.
final class RecognitionRoutingDecision {
  /// Creates an immutable decision with a short, presentation-safe explanation.
  const RecognitionRoutingDecision({required this.route, required this.reason});

  /// Selects the path that should be invoked next.
  final RecognitionRoute route;

  /// Records why the policy chose this route without exposing sensitive image data.
  final String reason;
}
