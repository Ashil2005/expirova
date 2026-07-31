part of '../date_parser.dart';

class _DateNumericParser {
  const _DateNumericParser._();

  static void parse(
    String normalized,
    DateTime referenceDate,
    List<ParsedDateValue> results,
  ) {
    _parseSeparated(normalized, referenceDate, results);
    _parseCompact(normalized, referenceDate, results);
  }

  static void _parseSeparated(
    String normalized,
    DateTime referenceDate,
    List<ParsedDateValue> results,
  ) {
    final List<String> parts = normalized.split('/');
    if (parts.length == 2) {
      final int? month = int.tryParse(parts[0]);
      final int? year = _resolveYear(parts[1], referenceDate.year);
      if (month != null && year != null) {
        _addParsedDate(
          results,
          year,
          month,
          1,
          DatePrecision.month,
          DateFormatHint.monthYear,
        );
      }
      return;
    }
    if (parts.length != 3 || parts.any((String part) => part.isEmpty)) {
      return;
    }
    if (parts[0].length == 4) {
      final int? year = int.tryParse(parts[0]);
      final int? month = int.tryParse(parts[1]);
      final int? day = int.tryParse(parts[2]);
      if (year != null && month != null && day != null) {
        _addParsedDate(
          results,
          year,
          month,
          day,
          DatePrecision.day,
          DateFormatHint.yearMonthDay,
        );
      }
      return;
    }

    final int? first = int.tryParse(parts[0]);
    final int? second = int.tryParse(parts[1]);
    final int? year = _resolveYear(parts[2], referenceDate.year);
    if (first == null || second == null || year == null) {
      return;
    }
    _addParsedDate(
      results,
      year,
      second,
      first,
      DatePrecision.day,
      DateFormatHint.dayMonthYear,
    );
    _addParsedDate(
      results,
      year,
      first,
      second,
      DatePrecision.day,
      DateFormatHint.monthDayYear,
    );
  }

  static void _parseCompact(
    String normalized,
    DateTime referenceDate,
    List<ParsedDateValue> results,
  ) {
    if (!RegExp(r'^[0-9]{6}(?:[0-9]{2})?$').hasMatch(normalized)) {
      return;
    }
    if (normalized.length == 8) {
      if (normalized.startsWith('19') || normalized.startsWith('20')) {
        _addParsedDate(
          results,
          int.parse(normalized.substring(0, 4)),
          int.parse(normalized.substring(4, 6)),
          int.parse(normalized.substring(6, 8)),
          DatePrecision.day,
          DateFormatHint.compactYearMonthDay,
        );
        return;
      }
      final int? year = _resolveYear(
        normalized.substring(4, 8),
        referenceDate.year,
      );
      if (year == null) {
        return;
      }
      final int first = int.parse(normalized.substring(0, 2));
      final int second = int.parse(normalized.substring(2, 4));
      _addParsedDate(
        results,
        year,
        second,
        first,
        DatePrecision.day,
        DateFormatHint.compactDayMonthYear,
      );
      _addParsedDate(
        results,
        year,
        first,
        second,
        DatePrecision.day,
        DateFormatHint.monthDayYear,
      );
      return;
    }

    final int first = int.parse(normalized.substring(0, 2));
    final int second = int.parse(normalized.substring(2, 4));
    final int third = int.parse(normalized.substring(4, 6));
    final int? trailingYear = _resolveYear(
      normalized.substring(4, 6),
      referenceDate.year,
    );
    final int? leadingYear = _resolveYear(
      normalized.substring(0, 2),
      referenceDate.year,
    );
    if (trailingYear != null) {
      _addParsedDate(
        results,
        trailingYear,
        second,
        first,
        DatePrecision.day,
        DateFormatHint.compactDayMonthYear,
      );
      _addParsedDate(
        results,
        trailingYear,
        first,
        second,
        DatePrecision.day,
        DateFormatHint.monthDayYear,
      );
    }
    if (leadingYear != null) {
      _addParsedDate(
        results,
        leadingYear,
        second,
        third,
        DatePrecision.day,
        DateFormatHint.compactYearMonthDay,
      );
    }
  }
}
