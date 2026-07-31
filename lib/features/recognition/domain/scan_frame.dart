/// Describes one saved capture without exposing camera or file plugin types to domain code.
final class ScanFrame {
  /// Creates immutable frame metadata used by multi-frame fusion and quality routing.
  ScanFrame({
    required this.id,
    required this.filePath,
    required this.capturedAt,
    required double sharpness,
    required double glare,
  }) : sharpness = sharpness.clamp(0.0, 1.0).toDouble(),
       glare = glare.clamp(0.0, 1.0).toDouble();

  /// Identifies a frame for traceability without exposing a camera-plugin identifier.
  final String id;

  /// Points to a temporary JPEG stored by the capture adapter for recognition work.
  final String filePath;

  /// Records capture time to preserve the ordering of a multi-frame burst.
  final DateTime capturedAt;

  /// Estimates focus clarity where one is sharp and zero is unusably blurred.
  final double sharpness;

  /// Estimates glare coverage where one indicates severe reflective obstruction.
  final double glare;

  /// Combines the two capture signals for simple guidance and routing decisions.
  double get qualityScore =>
      (sharpness * (1.0 - glare)).clamp(0.0, 1.0).toDouble();
}
