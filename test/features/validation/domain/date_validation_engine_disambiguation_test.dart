import 'package:expiro/features/validation/domain/date_candidate.dart';
import 'package:expiro/features/validation/domain/date_format_hint.dart';
import 'package:expiro/features/validation/domain/date_label_kind.dart';
import 'package:expiro/features/validation/domain/date_validation_engine.dart';
import 'package:expiro/features/validation/domain/date_validation_report.dart';
import 'package:expiro/features/validation/domain/date_validation_request.dart';
import 'package:expiro/features/validation/domain/validation_disposition.dart';
import 'package:expiro/features/validation/domain/validation_issue.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final DateValidationEngine engine = DateValidationEngine();
  final DateTime referenceDate = DateTime.utc(2026, 1, 1);

  DateValidationReport validate(
    String text, {
    List<DateFormatHint> expectedFormats = const <DateFormatHint>[],
    double confirmationThreshold = 0.75,
  }) {
    return engine.validate(
      DateValidationRequest(
        recognizedText: text,
        referenceDate: referenceDate,
        ocrConfidence: 0.92,
        expectedFormats: expectedFormats,
        confirmationThreshold: confirmationThreshold,
      ),
    );
  }

  group('DateValidationEngine label disambiguation', () {
    test('selects explicit expiry over manufacture', () {
      final DateValidationReport report = validate(
        'MFG 13/01/2026 EXP 13/01/2027',
      );

      expect(report.primaryExpiry?.date, DateTime.utc(2027, 1, 13));
      expect(report.primaryExpiry?.label, DateLabelKind.expiry);
      expect(report.disposition, ValidationDisposition.accepted);
    });

    test('marks reversed manufacture and expiry order for confirmation', () {
      final DateValidationReport report = validate(
        'MFG 13/01/2027 EXP 13/01/2026',
      );

      expect(report.disposition, ValidationDisposition.needsConfirmation);
      expect(
        report.issues.any(
          (ValidationIssue issue) =>
              issue.code == ValidationIssueCode.chronologicalConflict,
        ),
        isTrue,
      );
    });

    test('excludes a lot-associated date from primary expiry selection', () {
      final DateValidationReport report = validate(
        'LOT 13/12/2027 EXP 14/12/2028',
      );
      final DateCandidate lotCandidate = report.candidates.firstWhere(
        (DateCandidate candidate) => candidate.sourceText == '13/12/2027',
      );

      expect(lotCandidate.label, DateLabelKind.batchLot);
      expect(report.primaryExpiry?.date, DateTime.utc(2028, 12, 14));
    });

    test('rejects a batch-only OCR region', () {
      final DateValidationReport report = validate('BATCH 31/12/2028');

      expect(report.primaryExpiry, isNull);
      expect(report.disposition, ValidationDisposition.rejected);
    });

    test('infers later unlabeled date as expiry after manufacture', () {
      final DateValidationReport report = validate('MFG 13/01/2026 14/01/2027');

      expect(report.primaryExpiry?.date, DateTime.utc(2027, 1, 14));
      expect(report.primaryExpiry?.label, DateLabelKind.expiry);
      expect(
        report.primaryExpiry?.issues.any(
          (ValidationIssue issue) =>
              issue.code == ValidationIssueCode.inferredLabel,
        ),
        isTrue,
      );
    });

    test(
      'infers earlier unlabeled date as manufacture before explicit expiry',
      () {
        final DateValidationReport report = validate(
          '13/01/2026 EXP 14/01/2027',
        );
        final DateCandidate inferredManufacture = report.candidates.firstWhere(
          (DateCandidate candidate) => candidate.sourceText == '13/01/2026',
        );

        expect(inferredManufacture.label, DateLabelKind.manufacture);
        expect(report.primaryExpiry?.date, DateTime.utc(2027, 1, 14));
      },
    );

    test('uses date ordering when two labels are absent', () {
      final DateValidationReport report = validate('13/01/2026 14/01/2027');
      final List<DateCandidate> ordered = report.candidates
          .where(
            (DateCandidate candidate) =>
                candidate.label != DateLabelKind.batchLot,
          )
          .toList(growable: false);

      expect(ordered[0].label, DateLabelKind.manufacture);
      expect(report.primaryExpiry?.date, DateTime.utc(2027, 1, 14));
    });

    test('derives expiry from best-before months and manufacture date', () {
      final DateValidationReport report = validate(
        'MFG 07/2026 BEST BEFORE 12 MONTHS FROM MFG',
      );

      expect(report.primaryExpiry?.date, DateTime.utc(2027, 7, 1));
      expect(report.primaryExpiry?.label, DateLabelKind.expiry);
      expect(
        report.primaryExpiry?.latestPossibleDate,
        DateTime.utc(2027, 7, 31),
      );
    });

    test(
      'reports missing manufacture date for unanchored best-before period',
      () {
        final DateValidationReport report = validate(
          'EXP 13/01/2027 BEST BEFORE 12 MONTHS FROM MFG',
        );

        expect(
          report.issues.any(
            (ValidationIssue issue) =>
                issue.code == ValidationIssueCode.missingManufactureDate,
          ),
          isTrue,
        );
      },
    );

    test('recognizes packed date as manufacture evidence', () {
      final DateValidationReport report = validate(
        'PKD 13/03/2026 USE BY 13/03/2027',
      );

      expect(report.primaryExpiry?.date, DateTime.utc(2027, 3, 13));
      expect(
        report.candidates.any(
          (DateCandidate candidate) =>
              candidate.label == DateLabelKind.manufacture,
        ),
        isTrue,
      );
    });

    test('recognizes B.NO batch marker', () {
      final DateValidationReport report = validate(
        'B.NO 13/01/2027 EXP 14/01/2028',
      );

      expect(
        report.candidates.any(
          (DateCandidate candidate) =>
              candidate.label == DateLabelKind.batchLot,
        ),
        isTrue,
      );
      expect(report.primaryExpiry?.date, DateTime.utc(2028, 1, 14));
    });

    test('recognizes MFD manufacture marker', () {
      final DateValidationReport report = validate(
        'MFD 13/01/2026 EXP 14/01/2027',
      );

      expect(report.primaryExpiry?.date, DateTime.utc(2027, 1, 14));
      expect(
        report.candidates.any(
          (DateCandidate candidate) =>
              candidate.label == DateLabelKind.manufacture,
        ),
        isTrue,
      );
    });

    test('keeps already expired inventory dates as valid expiry evidence', () {
      final DateValidationReport report = validate('EXP 07/25');

      expect(report.primaryExpiry?.date, DateTime.utc(2025, 7, 1));
      expect(report.disposition, ValidationDisposition.accepted);
    });

    test('uses template context to choose month-day order', () {
      final DateValidationReport report = validate(
        'EXP 03/04/2027',
        expectedFormats: const <DateFormatHint>[DateFormatHint.monthDayYear],
      );

      expect(report.primaryExpiry?.date, DateTime.utc(2027, 3, 4));
      expect(report.primaryExpiry?.format, DateFormatHint.monthDayYear);
    });

    test('uses template context to choose day-month order', () {
      final DateValidationReport report = validate(
        'EXP 03/04/2027',
        expectedFormats: const <DateFormatHint>[DateFormatHint.dayMonthYear],
      );

      expect(report.primaryExpiry?.date, DateTime.utc(2027, 4, 3));
      expect(report.primaryExpiry?.format, DateFormatHint.dayMonthYear);
    });

    test('requires confirmation when an ambiguous token has no template', () {
      final DateValidationReport report = validate('EXP 03/04/2027');

      expect(report.disposition, ValidationDisposition.needsConfirmation);
      expect(
        report.primaryExpiry?.issues.any(
          (ValidationIssue issue) =>
              issue.code == ValidationIssueCode.ambiguousFormat,
        ),
        isTrue,
      );
    });

    test('honors a stricter confirmation threshold', () {
      final DateValidationReport report = validate(
        'EXP 13/01/2027',
        confirmationThreshold: 0.99,
      );

      expect(report.disposition, ValidationDisposition.needsConfirmation);
    });

    test('preserves a low-confidence inference for user confirmation', () {
      final DateValidationReport report = validate(
        '13/01/2027',
        confirmationThreshold: 0.9,
      );

      expect(report.primaryExpiry?.label, DateLabelKind.expiry);
      expect(report.disposition, ValidationDisposition.needsConfirmation);
    });
  });
}
