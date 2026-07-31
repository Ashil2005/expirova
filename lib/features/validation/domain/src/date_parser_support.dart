part of '../date_parser.dart';

void _addParsedDate(
  List<ParsedDateValue> results,
  int year,
  int month,
  int day,
  DatePrecision precision,
  DateFormatHint format,
) {
  if (!_isValidDate(year, month, day)) {
    return;
  }
  results.add(
    ParsedDateValue(
      date: DateTime.utc(year, month, day),
      precision: precision,
      format: format,
    ),
  );
}

List<ParsedDateValue> _deduplicateParsedDates(List<ParsedDateValue> values) {
  final Map<String, ParsedDateValue> unique = <String, ParsedDateValue>{};
  for (final ParsedDateValue value in values) {
    final String key =
        '${value.date.toIso8601String()}-${value.precision.name}';
    unique.putIfAbsent(key, () => value);
  }
  return unique.values.toList(growable: false);
}

bool _isValidDate(int year, int month, int day) {
  if (year < 1900 || year > 2300 || month < 1 || month > 12 || day < 1) {
    return false;
  }
  return day <= DateTime.utc(year, month + 1, 0).day;
}

int? _resolveYear(String value, int referenceYear) {
  final int? parsed = int.tryParse(value);
  if (parsed == null) {
    return null;
  }
  if (value.length == 4) {
    return parsed;
  }
  if (value.length != 2) {
    return null;
  }
  final int currentCentury = referenceYear - (referenceYear % 100);
  int resolved = currentCentury + parsed;
  if (resolved < referenceYear - 20) {
    resolved += 100;
  }
  if (resolved > referenceYear + 50) {
    resolved -= 100;
  }
  return resolved;
}
