import 'capture_guidance.dart';
import 'capture_quality.dart';

/// Converts lightweight luminance signals into stable capture guidance for the scanner overlay.
final class CaptureGuidancePolicy {
  /// Creates a stateless policy so thresholds can be unit-tested independently of camera plugins.
  const CaptureGuidancePolicy();

  /// Chooses the most useful instruction while prioritizing glare over focus hints.
  CaptureGuidance guidanceFor(CaptureQuality quality) {
    if (quality.glare >= 0.2) {
      return CaptureGuidance.glareDetected;
    }
    if (quality.sharpness < 0.2) {
      return CaptureGuidance.moveCloser;
    }
    if (quality.sharpness < 0.42) {
      return CaptureGuidance.holdSteady;
    }
    return CaptureGuidance.ready;
  }
}
