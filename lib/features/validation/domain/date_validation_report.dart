import 'date_candidate.dart';
import 'validation_disposition.dart';
import 'validation_issue.dart';

/// Returns all validation evidence required for an explainable confirmation decision.
final class DateValidationReport {
  /// Freezes candidate and issue collections before the report crosses a layer boundary.
  factory DateValidationReport({
    required DateCandidate? primaryExpiry,
    required ValidationDisposition disposition,
    required List<DateCandidate> candidates,
    required List<ValidationIssue> issues,
  }) {
    return DateValidationReport._(
      primaryExpiry: primaryExpiry,
      disposition: disposition,
      candidates: List<DateCandidate>.unmodifiable(candidates),
      issues: List<ValidationIssue>.unmodifiable(issues),
    );
  }

  const DateValidationReport._({
    required this.primaryExpiry,
    required this.disposition,
    required this.candidates,
    required this.issues,
  });

  /// Identifies the best expiry candidate or remains null when validation rejects OCR.
  final DateCandidate? primaryExpiry;

  /// Directs the UI to accept, confirm, or reject without returning a bare boolean.
  final ValidationDisposition disposition;

  /// Preserves every plausible date interpretation for transparent review.
  final List<DateCandidate> candidates;

  /// Preserves report-level concerns that may not belong to one candidate.
  final List<ValidationIssue> issues;

  /// Exposes the primary candidate score while safely representing rejection as zero.
  double get confidence => primaryExpiry?.confidence.score ?? 0.0;
}
