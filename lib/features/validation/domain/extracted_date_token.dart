/// Preserves a date-like OCR substring and its location for label-proximity analysis.
final class ExtractedDateToken {
  /// Creates an extracted token from the original OCR text.
  const ExtractedDateToken({
    required this.text,
    required this.startIndex,
    required this.endIndex,
  });

  /// Contains the unmodified OCR substring.
  final String text;

  /// Identifies the first character offset in the OCR text.
  final int startIndex;

  /// Identifies the exclusive final character offset in the OCR text.
  final int endIndex;
}
