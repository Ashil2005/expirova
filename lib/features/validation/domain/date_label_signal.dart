import 'date_label_kind.dart';

/// Quantifies nearby label evidence for one recovered date token.
final class DateLabelSignal {
  /// Creates a label signal with transparent proximity evidence.
  const DateLabelSignal({
    required this.label,
    required this.score,
    required this.keyword,
    required this.distance,
  });

  /// Identifies the nearest relevant package label.
  final DateLabelKind label;

  /// Normalizes label proximity evidence to the inclusive zero-to-one scale.
  final double score;

  /// Preserves the matching keyword when direct evidence exists.
  final String? keyword;

  /// Records character distance between the token and the keyword.
  final int? distance;
}
