part of '../date_validation_engine.dart';

class _DateValidationReportAssembler {
  const _DateValidationReportAssembler({
    required DateConfidenceCalculator confidenceCalculator,
  }) : _confidenceCalculator = confidenceCalculator;

  final DateConfidenceCalculator _confidenceCalculator;

  DateCandidate toCandidate(
    _CandidateDraft draft,
    DateValidationRequest request,
  ) {
    final ConfidenceBreakdown confidence = _confidenceCalculator.calculate(
      request: request,
      format: draft.value.format,
      label: draft.label,
      signal: draft.signal,
      inferredLabel: draft.inferredLabel,
      chronologicalConflict: draft.chronologicalConflict,
      correction: draft.correction,
    );
    return DateCandidate(
      date: draft.value.date,
      precision: draft.value.precision,
      label: draft.label,
      format: draft.value.format,
      sourceText: draft.sourceText,
      normalizedText: draft.normalizedText,
      startIndex: draft.startIndex,
      confidence: confidence,
      correction: draft.correction,
      issues: draft.issues,
    );
  }

  DateCandidate? selectPrimaryExpiry(
    List<DateCandidate> candidates,
    DateValidationRequest request,
  ) {
    final List<DateCandidate> expiry = candidates
        .where(
          (DateCandidate candidate) => candidate.label == DateLabelKind.expiry,
        )
        .toList(growable: false);
    if (expiry.isEmpty) {
      return null;
    }
    expiry.sort((DateCandidate left, DateCandidate right) {
      final int byConfidence = right.confidence.score.compareTo(
        left.confidence.score,
      );
      if (byConfidence != 0) {
        return byConfidence;
      }
      final bool leftMatchesTemplate = request.expectedFormats.contains(
        left.format,
      );
      final bool rightMatchesTemplate = request.expectedFormats.contains(
        right.format,
      );
      if (leftMatchesTemplate != rightMatchesTemplate) {
        return leftMatchesTemplate ? -1 : 1;
      }
      final bool leftCorrected = left.correction != null;
      final bool rightCorrected = right.correction != null;
      if (leftCorrected != rightCorrected) {
        return leftCorrected ? 1 : -1;
      }
      return left.date.compareTo(right.date);
    });
    return expiry.first;
  }

  ValidationDisposition dispositionFor(
    DateCandidate? primary,
    DateValidationRequest request,
  ) {
    if (primary == null) {
      return ValidationDisposition.rejected;
    }
    final bool needsConfirmation =
        primary.confidence.score < request.confirmationThreshold ||
        primary.correction != null ||
        primary.issues.any(
          (ValidationIssue issue) =>
              issue.code == ValidationIssueCode.ambiguousFormat ||
              issue.code == ValidationIssueCode.chronologicalConflict,
        );
    return needsConfirmation
        ? ValidationDisposition.needsConfirmation
        : ValidationDisposition.accepted;
  }
}
