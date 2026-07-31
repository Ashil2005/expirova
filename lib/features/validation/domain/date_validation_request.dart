import 'date_format_hint.dart';

/// Supplies deterministic OCR evidence and packaging context to the validation engine.
final class DateValidationRequest {
  /// Normalizes mutable input collections and numeric values at the domain boundary.
  factory DateValidationRequest({
    required String recognizedText,
    required DateTime referenceDate,
    double ocrConfidence = 0.75,
    double confirmationThreshold = 0.75,
    List<DateFormatHint> expectedFormats = const <DateFormatHint>[],
  }) {
    return DateValidationRequest._(
      recognizedText: recognizedText,
      referenceDate: DateTime.utc(
        referenceDate.year,
        referenceDate.month,
        referenceDate.day,
      ),
      ocrConfidence: _clamp(ocrConfidence),
      confirmationThreshold: _clamp(confirmationThreshold),
      expectedFormats: List<DateFormatHint>.unmodifiable(expectedFormats),
    );
  }

  const DateValidationRequest._({
    required this.recognizedText,
    required this.referenceDate,
    required this.ocrConfidence,
    required this.confirmationThreshold,
    required this.expectedFormats,
  });

  /// Contains raw, possibly noisy OCR text from a region-targeted recognition pass.
  final String recognizedText;

  /// Anchors two-digit years and chronology checks without depending on system time.
  final DateTime referenceDate;

  /// Carries the OCR subsystem's confidence on the inclusive zero-to-one scale.
  final double ocrConfidence;

  /// Defines when the UI must collect an explicit human confirmation.
  final double confirmationThreshold;

  /// Provides barcode-derived date-format expectations from a packaging template.
  final List<DateFormatHint> expectedFormats;

  static double _clamp(double value) {
    return value.clamp(0.0, 1.0).toDouble();
  }
}
