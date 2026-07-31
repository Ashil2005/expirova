import 'date_format_hint.dart';
import 'date_precision.dart';
import 'nearest_date_correction_result.dart';
import 'ocr_confusion_model.dart';
import 'ocr_correction_proposal.dart';
import 'parsed_date_value.dart';

/// Proposes a calendar-plausible date using weighted OCR-aware edit distance.
final class NearestDateCorrection {
  /// Creates a deterministic nearest-date correction helper.
  const NearestDateCorrection({
    OcrConfusionModel confusionModel = const OcrConfusionModel(),
  }) : _confusionModel = confusionModel;

  final OcrConfusionModel _confusionModel;

  /// Finds a low-cost correction for an impossible numeric three-part date token.
  NearestDateCorrectionResult? find({
    required String token,
    required DateTime referenceDate,
    required List<DateFormatHint> expectedFormats,
  }) {
    final String normalized = token
        .toUpperCase()
        .replaceAll(RegExp(r'\s+'), '')
        .replaceAll('.', '/')
        .replaceAll('-', '/');
    final List<String> parts = normalized.split('/');
    if (parts.length != 3 || parts.any((String part) => part.isEmpty)) {
      return null;
    }

    final _CorrectionShape? shape = _shapeFor(parts);
    if (shape == null) {
      return null;
    }
    _Candidate? best;
    for (final DateFormatHint format in shape.formats(expectedFormats)) {
      for (int month = 1; month <= 12; month++) {
        final int days = DateTime.utc(shape.year, month + 1, 0).day;
        for (int day = 1; day <= days; day++) {
          final String suggested = _format(shape.year, month, day, format);
          final double cost = _confusionModel.editDistance(
            normalized,
            suggested,
          );
          final ParsedDateValue value = ParsedDateValue(
            date: DateTime.utc(shape.year, month, day),
            precision: DatePrecision.day,
            format: format,
          );
          final _Candidate candidate = _Candidate(
            value: value,
            suggestedToken: suggested,
            cost: cost,
            calendarDistance: shape.calendarDistance(value),
          );
          if (_isBetter(candidate, best, expectedFormats)) {
            best = candidate;
          }
        }
      }
    }
    if (best == null || best.cost > 2.4) {
      return null;
    }

    return NearestDateCorrectionResult(
      value: best.value,
      proposal: OcrCorrectionProposal(
        originalToken: token,
        suggestedToken: best.suggestedToken,
        editCost: best.cost,
        substitutions: _describeChanges(normalized, best.suggestedToken),
      ),
    );
  }

  static _CorrectionShape? _shapeFor(List<String> parts) {
    if (parts[0].length == 4) {
      final int? year = int.tryParse(parts[0]);
      if (year == null || year < 1900 || year > 2300) {
        return null;
      }
      return _CorrectionShape(
        year: year,
        yearFirst: true,
        firstValue: _numericValue(parts[1]),
        secondValue: _numericValue(parts[2]),
      );
    }
    final int? year = int.tryParse(parts[2]);
    if (year == null || year < 1900 || year > 2300) {
      return null;
    }
    return _CorrectionShape(
      year: year,
      yearFirst: false,
      firstValue: _numericValue(parts[0]),
      secondValue: _numericValue(parts[1]),
    );
  }

  static int? _numericValue(String value) {
    return int.tryParse(
      value
          .replaceAll('O', '0')
          .replaceAll('I', '1')
          .replaceAll('B', '8')
          .replaceAll('S', '5'),
    );
  }

  static String _format(int year, int month, int day, DateFormatHint format) {
    final String twoMonth = month.toString().padLeft(2, '0');
    final String twoDay = day.toString().padLeft(2, '0');
    return switch (format) {
      DateFormatHint.yearMonthDay => '$year/$twoMonth/$twoDay',
      DateFormatHint.monthDayYear => '$twoMonth/$twoDay/$year',
      _ => '$twoDay/$twoMonth/$year',
    };
  }

  static bool _isBetter(
    _Candidate candidate,
    _Candidate? current,
    List<DateFormatHint> expectedFormats,
  ) {
    if (current == null || candidate.cost < current.cost) {
      return true;
    }
    if (candidate.cost > current.cost) {
      return false;
    }
    final bool candidateExpected = expectedFormats.contains(
      candidate.value.format,
    );
    final bool currentExpected = expectedFormats.contains(current.value.format);
    if (candidateExpected != currentExpected) {
      return candidateExpected;
    }
    if (candidate.calendarDistance != current.calendarDistance) {
      return candidate.calendarDistance < current.calendarDistance;
    }
    return candidate.suggestedToken.compareTo(current.suggestedToken) < 0;
  }

  static List<String> _describeChanges(String source, String target) {
    final List<String> changes = <String>[];
    final int sharedLength = source.length < target.length
        ? source.length
        : target.length;
    for (int index = 0; index < sharedLength; index++) {
      if (source[index] != target[index]) {
        changes.add('${source[index]}->${target[index]}');
      }
    }
    if (source.length != target.length) {
      changes.add('Length ${source.length}->${target.length}');
    }
    return changes;
  }
}

class _CorrectionShape {
  const _CorrectionShape({
    required this.year,
    required this.yearFirst,
    required this.firstValue,
    required this.secondValue,
  });

  final int year;
  final bool yearFirst;
  final int? firstValue;
  final int? secondValue;

  Iterable<DateFormatHint> formats(List<DateFormatHint> expectedFormats) {
    if (yearFirst) {
      return const <DateFormatHint>[DateFormatHint.yearMonthDay];
    }
    final bool expectsMdy = expectedFormats.contains(
      DateFormatHint.monthDayYear,
    );
    final bool expectsDmy = expectedFormats.contains(
      DateFormatHint.dayMonthYear,
    );
    if (expectsMdy && !expectsDmy) {
      return const <DateFormatHint>[DateFormatHint.monthDayYear];
    }
    if (expectsDmy && !expectsMdy) {
      return const <DateFormatHint>[DateFormatHint.dayMonthYear];
    }
    if (firstValue != null && firstValue! > 12) {
      return const <DateFormatHint>[DateFormatHint.dayMonthYear];
    }
    if (secondValue != null && secondValue! > 12) {
      return const <DateFormatHint>[DateFormatHint.monthDayYear];
    }
    return const <DateFormatHint>[
      DateFormatHint.dayMonthYear,
      DateFormatHint.monthDayYear,
    ];
  }

  int calendarDistance(ParsedDateValue value) {
    final int first = firstValue ?? 0;
    final int second = secondValue ?? 0;
    return switch (value.format) {
      DateFormatHint.yearMonthDay =>
        ((value.date.month - first).abs() * 31) +
            (value.date.day - second).abs(),
      DateFormatHint.monthDayYear =>
        ((value.date.month - first).abs() * 31) +
            (value.date.day - second).abs(),
      _ =>
        ((value.date.day - first).abs()) +
            ((value.date.month - second).abs() * 31),
    };
  }
}

class _Candidate {
  const _Candidate({
    required this.value,
    required this.suggestedToken,
    required this.cost,
    required this.calendarDistance,
  });

  final ParsedDateValue value;
  final String suggestedToken;
  final double cost;
  final int calendarDistance;
}
