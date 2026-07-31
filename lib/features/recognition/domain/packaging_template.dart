import '../../validation/domain/date_format_hint.dart';

/// Supplies barcode-derived packaging expectations that constrain expiry interpretation.
final class PackagingTemplate {
  /// Creates immutable product context collected from catalog and correction history.
  PackagingTemplate({
    required this.id,
    required this.barcode,
    required List<DateFormatHint> expectedFormats,
    this.expectedLabelHint,
    this.historicalCorrectionHints = const <String>[],
  }) : expectedFormats = List<DateFormatHint>.unmodifiable(expectedFormats);

  /// Identifies the versioned template independently of its product barcode.
  final String id;

  /// Associates this template with the product identity recovered from the barcode.
  final String barcode;

  /// Constrains otherwise ambiguous dates using known packaging date conventions.
  final List<DateFormatHint> expectedFormats;

  /// Carries a human-readable expected date-location cue for region-targeted OCR.
  final String? expectedLabelHint;

  /// Retains anonymized corrections that can guide later model and template refinement.
  final List<String> historicalCorrectionHints;
}
