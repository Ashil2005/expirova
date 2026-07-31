import 'recognition_mode.dart';

/// Stores user-controlled routing thresholds without coupling recognition to settings UI.
final class RecognitionPreferences {
  /// Creates immutable routing preferences with bounded escalation and confirmation thresholds.
  RecognitionPreferences({
    required this.mode,
    required this.allowCloudProcessing,
    required double cloudEscalationThreshold,
    required double confirmationThreshold,
  }) : cloudEscalationThreshold = cloudEscalationThreshold
           .clamp(0.0, 1.0)
           .toDouble(),
       confirmationThreshold = confirmationThreshold.clamp(0.0, 1.0).toDouble();

  /// Selects the privacy and quality behavior requested by the user.
  final RecognitionMode mode;

  /// Requires explicit user consent before image-derived data leaves the device.
  final bool allowCloudProcessing;

  /// Escalates a weak local result when its confidence is below this calibrated score.
  final double cloudEscalationThreshold;

  /// Requires human confirmation when validated expiry confidence falls below this score.
  final double confirmationThreshold;

  /// Returns adjusted thresholds or privacy controls without mutating a shared preference object.
  RecognitionPreferences copyWith({
    RecognitionMode? mode,
    bool? allowCloudProcessing,
    double? cloudEscalationThreshold,
    double? confirmationThreshold,
  }) {
    return RecognitionPreferences(
      mode: mode ?? this.mode,
      allowCloudProcessing: allowCloudProcessing ?? this.allowCloudProcessing,
      cloudEscalationThreshold:
          cloudEscalationThreshold ?? this.cloudEscalationThreshold,
      confirmationThreshold:
          confirmationThreshold ?? this.confirmationThreshold,
    );
  }
}
