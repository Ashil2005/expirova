/// Categorizes a transparent warning or rejection emitted by date validation.
enum ValidationIssueCode {
  /// OCR text did not contain a recognizable date-like token.
  noDateFound,

  /// A date-like token contained an impossible calendar value.
  impossibleDate,

  /// A correction was proposed using the OCR-aware edit-distance model.
  correctionProposed,

  /// A candidate lacks an explicit expiry or manufacture keyword.
  inferredLabel,

  /// Date ordering conflicts with manufacture-before-expiry expectations.
  chronologicalConflict,

  /// A batch or lot-associated token was deliberately excluded from expiry selection.
  batchLotExcluded,

  /// A best-before period could not be anchored to a manufacture date.
  missingManufactureDate,

  /// Several date interpretations remain equally plausible.
  ambiguousFormat,
}

/// Communicates an explainable validation observation to the UI and feedback queue.
final class ValidationIssue {
  /// Creates an immutable issue with a stable category and user-safe explanation.
  const ValidationIssue({required this.code, required this.message});

  /// Identifies the type of validation observation.
  final ValidationIssueCode code;

  /// Explains the observation without exposing low-level parser internals.
  final String message;
}
