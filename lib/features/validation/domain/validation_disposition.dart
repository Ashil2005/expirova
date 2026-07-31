/// Tells the presentation layer how a validation outcome should be handled.
enum ValidationDisposition {
  /// A high-confidence expiry candidate can be accepted automatically.
  accepted,

  /// A plausible candidate exists but requires user confirmation for training feedback.
  needsConfirmation,

  /// No plausible expiry candidate can be safely presented as a result.
  rejected,
}
