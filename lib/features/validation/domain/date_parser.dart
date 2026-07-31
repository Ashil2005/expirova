import 'date_format_hint.dart';
import 'date_precision.dart';
import 'parsed_date_value.dart';

part 'src/date_parser_numeric.dart';
part 'src/date_parser_support.dart';
part 'src/date_parser_textual.dart';

/// Parses date-like tokens without locale packages so the domain remains pure Dart.
final class DateParser {
  /// Creates a parser for the supported product-packaging date formats.
  const DateParser();

  /// Returns every calendar-plausible interpretation of a normalized OCR token.
  List<ParsedDateValue> parse({
    required String token,
    required DateTime referenceDate,
  }) {
    final String normalized = _normalize(token);
    final List<ParsedDateValue> results = <ParsedDateValue>[];
    _DateTextualParser.parse(normalized, referenceDate, results);
    _DateNumericParser.parse(normalized, referenceDate, results);
    return _deduplicateParsedDates(results);
  }

  static String _normalize(String token) {
    return token
        .toUpperCase()
        .replaceAll(RegExp(r'\s+'), '')
        .replaceAll('.', '/')
        .replaceAll('-', '/');
  }
}
