/// Describes lightweight real-time capture metrics derived from the camera luminance stream.
final class CaptureQuality {
  /// Creates bounded quality signals that drive guidance without treating them as OCR confidence.
  CaptureQuality({required double sharpness, required double glare})
    : sharpness = sharpness.clamp(0.0, 1.0).toDouble(),
      glare = glare.clamp(0.0, 1.0).toDouble();

  /// Estimates local contrast where low values often indicate blur or excessive distance.
  final double sharpness;

  /// Estimates saturated-luminance coverage where high values often indicate glare.
  final double glare;

  /// Combines signals into a compact burst-frame quality score.
  double get score => (sharpness * (1.0 - glare)).clamp(0.0, 1.0).toDouble();
}
