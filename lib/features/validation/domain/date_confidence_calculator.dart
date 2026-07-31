import 'confidence_breakdown.dart';
import 'date_format_hint.dart';
import 'date_label_kind.dart';
import 'date_label_signal.dart';
import 'date_validation_request.dart';
import 'ocr_correction_proposal.dart';

/// Calibrates explainable confidence from OCR, format, context, and chronology evidence.
final class DateConfidenceCalculator {
  /// Creates a deterministic confidence calculator.
  const DateConfidenceCalculator();

  /// Calculates normalized factors and a weighted score for one candidate.
  ConfidenceBreakdown calculate({
    required DateValidationRequest request,
    required DateFormatHint format,
    required DateLabelKind label,
    required DateLabelSignal signal,
    required bool inferredLabel,
    required bool chronologicalConflict,
    required OcrCorrectionProposal? correction,
  }) {
    final double formatScore = _formatScore(format);
    final double keywordScore = _keywordScore(signal, label, inferredLabel);
    final double chronologyScore = chronologicalConflict
        ? 0.1
        : (label == DateLabelKind.unknown ? 0.55 : 0.95);
    final double templateScore = _templateScore(
      request.expectedFormats,
      format,
    );
    final double correctionScore = _correctionScore(correction);
    final double score = _clamp(
      (request.ocrConfidence * 0.25) +
          (formatScore * 0.2) +
          (keywordScore * 0.2) +
          (chronologyScore * 0.15) +
          (templateScore * 0.12) +
          (correctionScore * 0.08),
    );

    return ConfidenceBreakdown(
      ocr: request.ocrConfidence,
      format: formatScore,
      keyword: keywordScore,
      chronology: chronologyScore,
      template: templateScore,
      correction: correctionScore,
      score: score,
    );
  }

  static double _formatScore(DateFormatHint format) {
    return switch (format) {
      DateFormatHint.yearMonthDay => 0.98,
      DateFormatHint.dayMonthYear || DateFormatHint.monthDayYear => 0.93,
      DateFormatHint.monthYear => 0.86,
      DateFormatHint.textualMonthYear => 0.9,
      DateFormatHint.compactDayMonthYear ||
      DateFormatHint.compactYearMonthDay => 0.8,
      DateFormatHint.bestBeforeMonthsFromManufacture => 0.78,
    };
  }

  static double _keywordScore(
    DateLabelSignal signal,
    DateLabelKind label,
    bool inferredLabel,
  ) {
    if (signal.label == label && signal.score > 0) {
      return _clamp(0.4 + (signal.score * 0.6));
    }
    if (inferredLabel) {
      return 0.45;
    }
    return label == DateLabelKind.unknown ? 0.25 : 0.4;
  }

  static double _templateScore(
    List<DateFormatHint> hints,
    DateFormatHint format,
  ) {
    if (hints.isEmpty) {
      return 0.7;
    }
    if (hints.contains(format)) {
      return 1;
    }
    final bool compatibleCompact =
        (format == DateFormatHint.compactDayMonthYear &&
            hints.contains(DateFormatHint.dayMonthYear)) ||
        (format == DateFormatHint.compactYearMonthDay &&
            hints.contains(DateFormatHint.yearMonthDay));
    return compatibleCompact ? 0.82 : 0.42;
  }

  static double _correctionScore(OcrCorrectionProposal? correction) {
    if (correction == null) {
      return 1;
    }
    return _clamp(0.78 - (correction.editCost * 0.18));
  }

  static double _clamp(double value) {
    return value.clamp(0.0, 1.0).toDouble();
  }
}
