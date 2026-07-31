import 'date_format_hint.dart';
import 'date_precision.dart';

/// Holds a calendar-plausible parse before contextual labeling and confidence scoring.
final class ParsedDateValue {
  /// Creates a parsed calendar value with its recovered precision and representation.
  const ParsedDateValue({
    required this.date,
    required this.precision,
    required this.format,
  });

  /// Stores the parsed calendar value in UTC; month-only values use day one.
  final DateTime date;

  /// Preserves whether the OCR token included a day.
  final DatePrecision precision;

  /// Records the date representation that produced the value.
  final DateFormatHint format;
}
