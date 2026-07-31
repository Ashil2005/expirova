/// Carries one OCR-normalized token variant and the correction evidence that produced it.
final class OcrVariant {
  /// Copies correction evidence to keep downstream confidence calculations immutable.
  factory OcrVariant({
    required String text,
    required double cost,
    required List<String> substitutions,
  }) {
    return OcrVariant._(
      text: text,
      cost: cost,
      substitutions: List<String>.unmodifiable(substitutions),
    );
  }

  const OcrVariant._({
    required this.text,
    required this.cost,
    required this.substitutions,
  });

  /// Contains a candidate token that can be passed to the strict date parser.
  final String text;

  /// Accumulates weighted OCR confusion costs.
  final double cost;

  /// Describes substitutions applied to create the candidate token.
  final List<String> substitutions;
}
