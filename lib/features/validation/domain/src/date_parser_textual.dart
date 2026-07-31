part of '../date_parser.dart';

class _DateTextualParser {
  const _DateTextualParser._();

  static void parse(
    String normalized,
    DateTime referenceDate,
    List<ParsedDateValue> results,
  ) {
    final String compact = normalized.replaceAll('/', '');
    final RegExpMatch? monthYear = RegExp(
      r'^([A-Z]+)([0-9]{2,4})$',
    ).firstMatch(compact);
    if (monthYear != null) {
      final int? month = _monthNumbers[monthYear.group(1)!];
      final int? year = _resolveYear(monthYear.group(2)!, referenceDate.year);
      if (month != null && year != null) {
        _addParsedDate(
          results,
          year,
          month,
          1,
          DatePrecision.month,
          DateFormatHint.textualMonthYear,
        );
      }
      return;
    }

    final RegExpMatch? dayMonthYear = RegExp(
      r'^([0-9]{1,2})([A-Z]+)([0-9]{2,4})$',
    ).firstMatch(compact);
    if (dayMonthYear == null) {
      return;
    }
    final int? day = int.tryParse(dayMonthYear.group(1)!);
    final int? month = _monthNumbers[dayMonthYear.group(2)!];
    final int? year = _resolveYear(dayMonthYear.group(3)!, referenceDate.year);
    if (day != null && month != null && year != null) {
      _addParsedDate(
        results,
        year,
        month,
        day,
        DatePrecision.day,
        DateFormatHint.dayMonthYear,
      );
    }
  }

  static const Map<String, int> _monthNumbers = <String, int>{
    'JAN': 1,
    'JANUARY': 1,
    'FEB': 2,
    'FEBRUARY': 2,
    'MAR': 3,
    'MARCH': 3,
    'APR': 4,
    'APRIL': 4,
    'MAY': 5,
    'JUN': 6,
    'JUNE': 6,
    'JUL': 7,
    'JULY': 7,
    'AUG': 8,
    'AUGUST': 8,
    'SEP': 9,
    'SEPT': 9,
    'SEPTEMBER': 9,
    'OCT': 10,
    'OCTOBER': 10,
    'NOV': 11,
    'NOVEMBER': 11,
    'DEC': 12,
    'DECEMBER': 12,
  };
}
