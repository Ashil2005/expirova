import 'confidence_breakdown.dart';
import 'date_format_hint.dart';
import 'date_label_kind.dart';
import 'date_precision.dart';
import 'ocr_correction_proposal.dart';
import 'validation_issue.dart';

/// Represents one calendar-plausible interpretation of a recovered packaging token.
final class DateCandidate {
  /// Freezes parser evidence and issues so a presented result cannot change unexpectedly.
  factory DateCandidate({
    required DateTime date,
    required DatePrecision precision,
    required DateLabelKind label,
    required DateFormatHint format,
    required String sourceText,
    required String normalizedText,
    required int startIndex,
    required ConfidenceBreakdown confidence,
    OcrCorrectionProposal? correction,
    List<ValidationIssue> issues = const <ValidationIssue>[],
  }) {
    return DateCandidate._(
      date: DateTime.utc(date.year, date.month, date.day),
      precision: precision,
      label: label,
      format: format,
      sourceText: sourceText,
      normalizedText: normalizedText,
      startIndex: startIndex,
      confidence: confidence,
      correction: correction,
      issues: List<ValidationIssue>.unmodifiable(issues),
    );
  }

  const DateCandidate._({
    required this.date,
    required this.precision,
    required this.label,
    required this.format,
    required this.sourceText,
    required this.normalizedText,
    required this.startIndex,
    required this.confidence,
    required this.correction,
    required this.issues,
  });

  /// Stores the normalized calendar value; month-only values use the first day.
  final DateTime date;

  /// Preserves whether the day was actually visible on the package.
  final DatePrecision precision;

  /// Identifies whether the candidate is expiry, manufacture, batch/lot, or unknown.
  final DateLabelKind label;

  /// Records the parser representation selected for this candidate.
  final DateFormatHint format;

  /// Preserves the unmodified OCR substring for reviewer traceability.
  final String sourceText;

  /// Preserves the token that the parser used after harmless normalization.
  final String normalizedText;

  /// Locates the source token in the original OCR text for keyword-proximity review.
  final int startIndex;

  /// Explains the calibrated score instead of exposing a bare validity flag.
  final ConfidenceBreakdown confidence;

  /// Describes an OCR correction when a direct parse was not plausible.
  final OcrCorrectionProposal? correction;

  /// Lists warnings, exclusions, and correction evidence associated with this candidate.
  final List<ValidationIssue> issues;

  /// Returns the latest possible calendar day when the package supplied only a month.
  DateTime get latestPossibleDate {
    if (precision == DatePrecision.day) {
      return date;
    }
    return DateTime.utc(date.year, date.month + 1, 0);
  }
}
