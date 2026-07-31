/// Records the lowest-cost OCR-aware change that made a date candidate plausible.
final class OcrCorrectionProposal {
  /// Copies substitutions to prevent callers from mutating validation evidence.
  factory OcrCorrectionProposal({
    required String originalToken,
    required String suggestedToken,
    required double editCost,
    required List<String> substitutions,
  }) {
    return OcrCorrectionProposal._(
      originalToken: originalToken,
      suggestedToken: suggestedToken,
      editCost: editCost,
      substitutions: List<String>.unmodifiable(substitutions),
    );
  }

  const OcrCorrectionProposal._({
    required this.originalToken,
    required this.suggestedToken,
    required this.editCost,
    required this.substitutions,
  });

  /// Preserves the token returned by OCR before any correction was considered.
  final String originalToken;

  /// Provides the nearest calendar-plausible representation of the token.
  final String suggestedToken;

  /// Measures weighted edit distance, where OCR confusions cost less than edits.
  final double editCost;

  /// Lists the substitutions used to explain the correction to a reviewer.
  final List<String> substitutions;
}
