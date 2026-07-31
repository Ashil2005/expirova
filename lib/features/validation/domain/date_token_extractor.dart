import 'extracted_date_token.dart';

/// Finds date-like substrings before parsing so surrounding labels stay available.
final class DateTokenExtractor {
  /// Creates a token extractor with the complete supported pattern set.
  const DateTokenExtractor();

  /// Extracts longest non-overlapping candidate tokens in source order.
  List<ExtractedDateToken> extract(String text) {
    final String normalized = text.toUpperCase();
    final List<_TokenMatch> matches = <_TokenMatch>[];

    for (final RegExp pattern in _patterns) {
      for (final RegExpMatch match in pattern.allMatches(normalized)) {
        final String value = match.group(0)!;
        matches.add(
          _TokenMatch(
            startIndex: match.start,
            endIndex: match.end,
            text: value,
          ),
        );
      }
    }

    matches.sort(_compareMatches);
    final List<ExtractedDateToken> extracted = <ExtractedDateToken>[];
    for (final _TokenMatch match in matches) {
      final bool overlaps = extracted.any(
        (ExtractedDateToken token) =>
            match.startIndex < token.endIndex &&
            token.startIndex < match.endIndex,
      );
      if (!overlaps) {
        extracted.add(
          ExtractedDateToken(
            text: text.substring(match.startIndex, match.endIndex),
            startIndex: match.startIndex,
            endIndex: match.endIndex,
          ),
        );
      }
    }
    return extracted;
  }

  static int _compareMatches(_TokenMatch left, _TokenMatch right) {
    final int byStart = left.startIndex.compareTo(right.startIndex);
    if (byStart != 0) {
      return byStart;
    }
    return right.length.compareTo(left.length);
  }

  static final List<RegExp> _patterns = <RegExp>[
    RegExp(
      r'\b[0-9OIBS]{4}\s*[-./]\s*[0-9OIBS]{1,2}\s*[-./]\s*[0-9OIBS]{1,2}\b',
    ),
    RegExp(
      r'\b[0-9OIBS]{1,2}\s*[-./]\s*[0-9OIBS]{1,2}\s*[-./]\s*[0-9OIBS]{2,4}\b',
    ),
    RegExp(
      r'\b[0-9OIBS]{1,2}\s*(?:JAN(?:UARY)?|FEB(?:RUARY)?|MAR(?:CH)?|APR(?:IL)?|MAY|JUN(?:E)?|JUL(?:Y)?|AUG(?:UST)?|SEP(?:T(?:EMBER)?)?|OCT(?:OBER)?|NOV(?:EMBER)?|DEC(?:EMBER)?)\s*[-./]?\s*[0-9OIBS]{2,4}\b',
    ),
    RegExp(
      r'\b(?:JAN(?:UARY)?|FEB(?:RUARY)?|MAR(?:CH)?|APR(?:IL)?|MAY|JUN(?:E)?|JUL(?:Y)?|AUG(?:UST)?|SEP(?:T(?:EMBER)?)?|OCT(?:OBER)?|NOV(?:EMBER)?|DEC(?:EMBER)?)\s*[-./]?\s*[0-9OIBS]{2,4}\b',
    ),
    RegExp(r'\b[0-9OIBS]{8}\b'),
    RegExp(r'\b[0-9OIBS]{6}\b'),
    RegExp(r'\b[0-9OIBS]{1,2}\s*[-./]\s*[0-9OIBS]{2,4}\b'),
  ];
}

class _TokenMatch {
  const _TokenMatch({
    required this.startIndex,
    required this.endIndex,
    required this.text,
  });

  final int startIndex;
  final int endIndex;
  final String text;

  int get length => endIndex - startIndex;
}
