/// Makes every contribution to an expiry confidence score visible and testable.
final class ConfidenceBreakdown {
  /// Creates a calibrated set of normalized confidence contributions.
  const ConfidenceBreakdown({
    required this.ocr,
    required this.format,
    required this.keyword,
    required this.chronology,
    required this.template,
    required this.correction,
    required this.score,
  });

  /// Carries the upstream OCR engine's confidence after clamping to the unit interval.
  final double ocr;

  /// Scores how unambiguously the token matches a supported date representation.
  final double format;

  /// Scores nearby EXP, MFG, or batch/lot label evidence.
  final double keyword;

  /// Scores consistency with manufacture-before-expiry ordering.
  final double chronology;

  /// Scores alignment with barcode-derived packaging expectations.
  final double template;

  /// Penalizes corrections according to weighted OCR-aware edit distance.
  final double correction;

  /// Provides the calibrated final confidence in the inclusive range from zero to one.
  final double score;
}
