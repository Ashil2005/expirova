import 'package:expiro/features/validation/domain/date_candidate.dart';
import 'package:expiro/features/validation/domain/date_format_hint.dart';
import 'package:expiro/features/validation/domain/date_precision.dart';
import 'package:expiro/features/validation/domain/date_validation_engine.dart';
import 'package:expiro/features/validation/domain/date_validation_report.dart';
import 'package:expiro/features/validation/domain/date_validation_request.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final DateValidationEngine engine = DateValidationEngine();
  final DateTime referenceDate = DateTime.utc(2026, 1, 1);

  DateValidationRequest requestFor(_FormatScenario scenario) {
    return DateValidationRequest(
      recognizedText: scenario.text,
      referenceDate: referenceDate,
      ocrConfidence: 0.92,
      expectedFormats: <DateFormatHint>[scenario.format],
    );
  }

  group('DateValidationEngine supported packaging formats', () {
    final List<_FormatScenario> scenarios = <_FormatScenario>[
      _FormatScenario(
        name: 'day month year with slashes',
        text: 'EXP 31/07/2027',
        expectedDate: DateTime.utc(2027, 7, 31),
        precision: DatePrecision.day,
        format: DateFormatHint.dayMonthYear,
      ),
      _FormatScenario(
        name: 'day month year with hyphens',
        text: 'EXP 31-07-2027',
        expectedDate: DateTime.utc(2027, 7, 31),
        precision: DatePrecision.day,
        format: DateFormatHint.dayMonthYear,
      ),
      _FormatScenario(
        name: 'day month year with dots',
        text: 'EXP 31.07.2027',
        expectedDate: DateTime.utc(2027, 7, 31),
        precision: DatePrecision.day,
        format: DateFormatHint.dayMonthYear,
      ),
      _FormatScenario(
        name: 'month day year',
        text: 'EXP 07/31/2027',
        expectedDate: DateTime.utc(2027, 7, 31),
        precision: DatePrecision.day,
        format: DateFormatHint.monthDayYear,
      ),
      _FormatScenario(
        name: 'ISO year month day',
        text: 'EXP 2027-07-31',
        expectedDate: DateTime.utc(2027, 7, 31),
        precision: DatePrecision.day,
        format: DateFormatHint.yearMonthDay,
      ),
      _FormatScenario(
        name: 'month year with hyphen',
        text: 'EXP 07-27',
        expectedDate: DateTime.utc(2027, 7, 1),
        precision: DatePrecision.month,
        format: DateFormatHint.monthYear,
      ),
      _FormatScenario(
        name: 'month year with slash',
        text: 'EXP 07/2027',
        expectedDate: DateTime.utc(2027, 7, 1),
        precision: DatePrecision.month,
        format: DateFormatHint.monthYear,
      ),
      _FormatScenario(
        name: 'compact textual month',
        text: 'EXP JUL2027',
        expectedDate: DateTime.utc(2027, 7, 1),
        precision: DatePrecision.month,
        format: DateFormatHint.textualMonthYear,
      ),
      _FormatScenario(
        name: 'full textual month',
        text: 'EXP JULY 2027',
        expectedDate: DateTime.utc(2027, 7, 1),
        precision: DatePrecision.month,
        format: DateFormatHint.textualMonthYear,
      ),
      _FormatScenario(
        name: 'day textual month year',
        text: 'EXP 31 JUL 2027',
        expectedDate: DateTime.utc(2027, 7, 31),
        precision: DatePrecision.day,
        format: DateFormatHint.dayMonthYear,
      ),
      _FormatScenario(
        name: 'compact day month year',
        text: 'EXP 31072027',
        expectedDate: DateTime.utc(2027, 7, 31),
        precision: DatePrecision.day,
        format: DateFormatHint.compactDayMonthYear,
      ),
      _FormatScenario(
        name: 'compact year month day',
        text: 'EXP 20270731',
        expectedDate: DateTime.utc(2027, 7, 31),
        precision: DatePrecision.day,
        format: DateFormatHint.compactYearMonthDay,
      ),
      _FormatScenario(
        name: 'compact six digit day month year',
        text: 'EXP 310727',
        expectedDate: DateTime.utc(2027, 7, 31),
        precision: DatePrecision.day,
        format: DateFormatHint.compactDayMonthYear,
      ),
      _FormatScenario(
        name: 'compact six digit year month day',
        text: 'EXP 270731',
        expectedDate: DateTime.utc(2027, 7, 31),
        precision: DatePrecision.day,
        format: DateFormatHint.compactYearMonthDay,
      ),
      _FormatScenario(
        name: 'spaced dot-matrix separators',
        text: 'EXP 31 / 07 / 2027',
        expectedDate: DateTime.utc(2027, 7, 31),
        precision: DatePrecision.day,
        format: DateFormatHint.dayMonthYear,
      ),
      _FormatScenario(
        name: 'two digit calendar year',
        text: 'EXP: 31/07/27',
        expectedDate: DateTime.utc(2027, 7, 31),
        precision: DatePrecision.day,
        format: DateFormatHint.dayMonthYear,
      ),
      _FormatScenario(
        name: 'best-before month year',
        text: 'BEST BEFORE: 07.2027',
        expectedDate: DateTime.utc(2027, 7, 1),
        precision: DatePrecision.month,
        format: DateFormatHint.monthYear,
      ),
      _FormatScenario(
        name: 'month-only January',
        text: 'EXP 01/2028',
        expectedDate: DateTime.utc(2028, 1, 1),
        precision: DatePrecision.month,
        format: DateFormatHint.monthYear,
      ),
      _FormatScenario(
        name: 'leap day',
        text: 'EXP 29/02/2028',
        expectedDate: DateTime.utc(2028, 2, 29),
        precision: DatePrecision.day,
        format: DateFormatHint.dayMonthYear,
      ),
      _FormatScenario(
        name: 'full April month name',
        text: 'EXP APRIL2028',
        expectedDate: DateTime.utc(2028, 4, 1),
        precision: DatePrecision.month,
        format: DateFormatHint.textualMonthYear,
      ),
      _FormatScenario(
        name: 'template-resolved ambiguous date',
        text: 'EXP 03/04/2027',
        expectedDate: DateTime.utc(2027, 3, 4),
        precision: DatePrecision.day,
        format: DateFormatHint.monthDayYear,
      ),
      _FormatScenario(
        name: 'December textual month name',
        text: 'EXP DEC-2029',
        expectedDate: DateTime.utc(2029, 12, 1),
        precision: DatePrecision.month,
        format: DateFormatHint.textualMonthYear,
      ),
    ];

    for (final _FormatScenario scenario in scenarios) {
      test('parses ${scenario.name}', () {
        final DateValidationReport report = engine.validate(
          requestFor(scenario),
        );
        final DateCandidate? primary = report.primaryExpiry;

        expect(primary, isNotNull);
        expect(primary?.date, scenario.expectedDate);
        expect(primary?.precision, scenario.precision);
        expect(primary?.format, scenario.format);
      });
    }
  });
}

class _FormatScenario {
  const _FormatScenario({
    required this.name,
    required this.text,
    required this.expectedDate,
    required this.precision,
    required this.format,
  });

  final String name;
  final String text;
  final DateTime expectedDate;
  final DatePrecision precision;
  final DateFormatHint format;
}
