import 'ocr_variant.dart';

/// Encodes known dot-matrix OCR confusions and weighted edit-distance operations.
final class OcrConfusionModel {
  /// Creates the documented OCR confusion model.
  const OcrConfusionModel();

  /// Generates bounded, lower-cost token alternatives for date parsing.
  List<OcrVariant> variants(String token, {int maxEdits = 3}) {
    final List<OcrVariant> queue = <OcrVariant>[
      OcrVariant(
        text: token.toUpperCase(),
        cost: 0,
        substitutions: const <String>[],
      ),
    ];
    final Map<String, OcrVariant> bestByText = <String, OcrVariant>{
      token.toUpperCase(): queue.first,
    };
    int cursor = 0;
    while (cursor < queue.length) {
      final OcrVariant current = queue[cursor++];
      if (current.substitutions.length >= maxEdits) {
        continue;
      }
      for (int index = 0; index < current.text.length; index++) {
        final String source = current.text[index];
        for (final _ConfusionReplacement replacement in _replacementsFor(
          source,
        )) {
          final String nextText = current.text.replaceRange(
            index,
            index + 1,
            replacement.value,
          );
          final double nextCost = current.cost + replacement.cost;
          final OcrVariant? existing = bestByText[nextText];
          if (existing != null && existing.cost <= nextCost) {
            continue;
          }
          final OcrVariant next = OcrVariant(
            text: nextText,
            cost: nextCost,
            substitutions: <String>[
              ...current.substitutions,
              '$source→${replacement.value}',
            ],
          );
          bestByText[nextText] = next;
          queue.add(next);
        }
      }
    }
    return bestByText.values.toList(growable: false);
  }

  /// Calculates weighted Levenshtein distance using the documented confusion pairs.
  double editDistance(String source, String target) {
    final String left = source.toUpperCase();
    final String right = target.toUpperCase();
    final List<List<double>> matrix = List<List<double>>.generate(
      left.length + 1,
      (int row) => List<double>.filled(right.length + 1, 0),
    );
    for (int row = 0; row <= left.length; row++) {
      matrix[row][0] = row.toDouble();
    }
    for (int column = 0; column <= right.length; column++) {
      matrix[0][column] = column.toDouble();
    }
    for (int row = 1; row <= left.length; row++) {
      for (int column = 1; column <= right.length; column++) {
        final double substitution =
            matrix[row - 1][column - 1] +
            _substitutionCost(left[row - 1], right[column - 1]);
        final double insertion = matrix[row][column - 1] + 1;
        final double deletion = matrix[row - 1][column] + 1;
        matrix[row][column] = _minimum(substitution, insertion, deletion);
      }
    }
    return matrix[left.length][right.length];
  }

  static Iterable<_ConfusionReplacement> _replacementsFor(String value) {
    return switch (value) {
      'O' => const <_ConfusionReplacement>[_ConfusionReplacement('0', 0.2)],
      'B' => const <_ConfusionReplacement>[_ConfusionReplacement('8', 0.2)],
      'S' => const <_ConfusionReplacement>[_ConfusionReplacement('5', 0.2)],
      'I' => const <_ConfusionReplacement>[
        _ConfusionReplacement('1', 0.2),
        _ConfusionReplacement('7', 0.2),
      ],
      '1' => const <_ConfusionReplacement>[_ConfusionReplacement('7', 0.4)],
      '7' => const <_ConfusionReplacement>[_ConfusionReplacement('1', 0.4)],
      _ => const <_ConfusionReplacement>[],
    };
  }

  static double _substitutionCost(String source, String target) {
    if (source == target) {
      return 0;
    }
    final Set<String> pair = <String>{source, target};
    if (pair.containsAll(<String>{'O', '0'}) ||
        pair.containsAll(<String>{'B', '8'}) ||
        pair.containsAll(<String>{'S', '5'}) ||
        pair.containsAll(<String>{'I', '1'}) ||
        pair.containsAll(<String>{'I', '7'})) {
      return 0.2;
    }
    if (pair.containsAll(<String>{'1', '7'})) {
      return 0.4;
    }
    return 1;
  }

  static double _minimum(double first, double second, double third) {
    return first < second
        ? (first < third ? first : third)
        : (second < third ? second : third);
  }
}

class _ConfusionReplacement {
  const _ConfusionReplacement(this.value, this.cost);

  final String value;
  final double cost;
}
