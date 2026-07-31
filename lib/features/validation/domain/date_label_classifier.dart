import 'date_label_kind.dart';
import 'date_label_signal.dart';

/// Classifies date tokens from nearby packaging keywords rather than token shape alone.
final class DateLabelClassifier {
  /// Creates a keyword-proximity classifier for expiry, manufacture, and batch labels.
  const DateLabelClassifier();

  /// Finds the strongest nearby label signal for a token span.
  DateLabelSignal classify({
    required String text,
    required int tokenStart,
    required int tokenEnd,
  }) {
    final String normalized = text.toUpperCase();
    DateLabelSignal best = const DateLabelSignal(
      label: DateLabelKind.unknown,
      score: 0,
      keyword: null,
      distance: null,
    );
    for (final _KeywordPattern pattern in _patterns) {
      for (final RegExpMatch match in pattern.expression.allMatches(
        normalized,
      )) {
        if (match.end > tokenStart) {
          continue;
        }
        final int distance = _distance(
          match.start,
          match.end,
          tokenStart,
          tokenEnd,
        );
        if (distance > 10) {
          continue;
        }
        final double proximity = 1 - (distance / 48);
        final double directionWeight = match.start >= tokenEnd ? 0.88 : 1;
        final double score =
            (0.35 + (0.65 * proximity)) * pattern.weight * directionWeight;
        if (score > best.score) {
          best = DateLabelSignal(
            label: pattern.label,
            score: score.clamp(0.0, 1.0).toDouble(),
            keyword: match.group(0),
            distance: distance,
          );
        }
      }
    }
    return best;
  }

  static int _distance(
    int labelStart,
    int labelEnd,
    int tokenStart,
    int tokenEnd,
  ) {
    if (labelEnd < tokenStart) {
      return tokenStart - labelEnd;
    }
    if (tokenEnd < labelStart) {
      return labelStart - tokenEnd;
    }
    return 0;
  }

  static final List<_KeywordPattern> _patterns = <_KeywordPattern>[
    _KeywordPattern(
      DateLabelKind.expiry,
      RegExp(r'\bEXP(?:IRY|IRES|IRATION)?\b'),
      1,
    ),
    _KeywordPattern(DateLabelKind.expiry, RegExp(r'\bUSE\s*BY\b'), 1),
    _KeywordPattern(DateLabelKind.expiry, RegExp(r'\bBEST\s*BEFORE\b'), 1),
    _KeywordPattern(DateLabelKind.expiry, RegExp(r'\bBBE?\b'), 0.9),
    _KeywordPattern(DateLabelKind.manufacture, RegExp(r'\bMFG\b'), 1),
    _KeywordPattern(DateLabelKind.manufacture, RegExp(r'\bMFD\b'), 1),
    _KeywordPattern(
      DateLabelKind.manufacture,
      RegExp(r'\bMANUFACT(?:URE|URED|URING)?\b'),
      1,
    ),
    _KeywordPattern(DateLabelKind.manufacture, RegExp(r'\bPKD\b'), 0.9),
    _KeywordPattern(DateLabelKind.manufacture, RegExp(r'\bPACKED\b'), 0.9),
    _KeywordPattern(DateLabelKind.batchLot, RegExp(r'\bBATCH\b'), 1),
    _KeywordPattern(DateLabelKind.batchLot, RegExp(r'\bLOT(?:\s*NO)?\b'), 1),
    _KeywordPattern(DateLabelKind.batchLot, RegExp(r'\bB\.?\s*NO\.?\b'), 1),
    _KeywordPattern(DateLabelKind.batchLot, RegExp(r'\bBN\b'), 0.8),
  ];
}

class _KeywordPattern {
  const _KeywordPattern(this.label, this.expression, this.weight);

  final DateLabelKind label;
  final RegExp expression;
  final double weight;
}
