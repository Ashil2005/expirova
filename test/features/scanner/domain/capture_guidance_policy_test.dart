import 'package:expiro/features/scanner/domain/capture_guidance.dart';
import 'package:expiro/features/scanner/domain/capture_guidance_policy.dart';
import 'package:expiro/features/scanner/domain/capture_quality.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const CaptureGuidancePolicy policy = CaptureGuidancePolicy();

  test('prioritizes glare guidance over focus guidance', () {
    expect(
      policy.guidanceFor(CaptureQuality(sharpness: 0.1, glare: 0.3)),
      CaptureGuidance.glareDetected,
    );
  });

  test('asks users to move closer for very low local contrast', () {
    expect(
      policy.guidanceFor(CaptureQuality(sharpness: 0.1, glare: 0.0)),
      CaptureGuidance.moveCloser,
    );
  });

  test('marks a clear low-glare frame as ready', () {
    expect(
      policy.guidanceFor(CaptureQuality(sharpness: 0.8, glare: 0.02)),
      CaptureGuidance.ready,
    );
  });
}
