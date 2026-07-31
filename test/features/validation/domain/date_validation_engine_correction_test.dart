import 'package:expiro/features/validation/domain/date_candidate.dart';
import 'package:expiro/features/validation/domain/date_validation_engine.dart';
import 'package:expiro/features/validation/domain/date_validation_report.dart';
import 'package:expiro/features/validation/domain/date_validation_request.dart';
import 'package:expiro/features/validation/domain/ocr_confusion_model.dart';
import 'package:expiro/features/validation/domain/validation_disposition.dart';
import 'package:expiro/features/validation/domain/validation_issue.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final DateValidationEngine engine = DateValidationEngine();
  final DateTime referenceDate = DateTime.utc(2026, 1, 1);

  DateValidationReport validate(
    String text, {
    double ocrConfidence = 0.92,
    double confirmationThreshold = 0.75,
  }) {
    return engine.validate(
      DateValidationRequest(
        recognizedText: text,
        referenceDate: referenceDate,
        ocrConfidence: ocrConfidence,
        confirmationThreshold: confirmationThreshold,
      ),
    );
  }

  group('DateValidationEngine OCR correction model', () {
    test(
      'proposes a nearest plausible correction for impossible day and month',
      () {
        final DateValidationReport report = validate('EXP 33/18/2027');

        expect(report.primaryExpiry?.date.year, 2027);
        expect(report.primaryExpiry?.correction, isNotNull);
        expect(report.disposition, ValidationDisposition.needsConfirmation);
      },
    );

    test('proposes a correction for a non-leap February day', () {
      final DateValidationReport report = validate('EXP 31/02/2027');

      expect(report.primaryExpiry, isNotNull);
      expect(report.primaryExpiry?.correction, isNotNull);
      expect(report.disposition, ValidationDisposition.needsConfirmation);
    });

    test('corrects impossible ISO month', () {
      final DateValidationReport report = validate('EXP 2027-13-31');

      expect(report.primaryExpiry?.date, DateTime.utc(2027, 12, 31));
      expect(report.primaryExpiry?.correction?.suggestedToken, '2027/12/31');
    });

    test('corrects O and I dot-matrix confusions', () {
      final DateValidationReport report = validate('EXP 3I/O7/2O27');

      expect(report.primaryExpiry?.date, DateTime.utc(2027, 7, 31));
      expect(report.primaryExpiry?.correction, isNotNull);
    });

    test('corrects B to eight', () {
      final DateValidationReport report = validate('EXP 2B/O2/2O27');

      expect(report.primaryExpiry?.date, DateTime.utc(2027, 2, 28));
      expect(report.primaryExpiry?.correction, isNotNull);
    });

    test('corrects S to five', () {
      final DateValidationReport report = validate('EXP 1S/O5/2O27');

      expect(report.primaryExpiry?.date, DateTime.utc(2027, 5, 15));
      expect(report.primaryExpiry?.correction, isNotNull);
    });

    test('corrects seven to one when an invalid day requires it', () {
      final DateValidationReport report = validate('EXP 71/07/2027');

      expect(report.primaryExpiry?.date, DateTime.utc(2027, 7, 11));
      expect(report.primaryExpiry?.correction?.substitutions, contains('7→1'));
    });

    test('rejects an impossible token without a bounded correction', () {
      final DateValidationReport report = validate('EXP 99/99/9999');

      expect(report.primaryExpiry, isNull);
      expect(report.disposition, ValidationDisposition.rejected);
      expect(
        report.issues.any(
          (ValidationIssue issue) =>
              issue.code == ValidationIssueCode.impossibleDate,
        ),
        isTrue,
      );
    });

    test('keeps all confidence factors in the unit interval', () {
      final DateValidationReport report = validate('EXP 3I/O7/2O27');
      final DateCandidate primary = report.primaryExpiry!;
      final List<double> factors = <double>[
        primary.confidence.ocr,
        primary.confidence.format,
        primary.confidence.keyword,
        primary.confidence.chronology,
        primary.confidence.template,
        primary.confidence.correction,
        primary.confidence.score,
      ];

      for (final double factor in factors) {
        expect(factor, inInclusiveRange(0, 1));
      }
    });

    test('forces confirmation for a corrected result even above threshold', () {
      final DateValidationReport report = validate(
        'EXP 3I/O7/2O27',
        confirmationThreshold: 0.5,
      );

      expect(report.confidence, greaterThan(0.5));
      expect(report.disposition, ValidationDisposition.needsConfirmation);
    });

    test('requires confirmation for low upstream OCR confidence', () {
      final DateValidationReport report = validate(
        'EXP 13/01/2027',
        ocrConfidence: 0.2,
      );

      expect(report.disposition, ValidationDisposition.needsConfirmation);
    });

    test('clamps high OCR confidence at one', () {
      final DateValidationReport report = validate(
        'EXP 13/01/2027',
        ocrConfidence: 1.5,
      );

      expect(report.primaryExpiry?.confidence.ocr, 1);
    });

    test('clamps negative OCR confidence at zero', () {
      final DateValidationReport report = validate(
        'EXP 13/01/2027',
        ocrConfidence: -0.5,
      );

      expect(report.primaryExpiry?.confidence.ocr, 0);
    });

    test('returns a no-date report for arbitrary text', () {
      final DateValidationReport report = validate(
        'the expiry ink is unreadable',
      );

      expect(report.disposition, ValidationDisposition.rejected);
      expect(report.issues.single.code, ValidationIssueCode.noDateFound);
    });

    test('uses a lower cost for documented O to zero confusion', () {
      const OcrConfusionModel confusionModel = OcrConfusionModel();

      expect(confusionModel.editDistance('O7', '07'), lessThan(1));
      expect(confusionModel.editDistance('X7', '07'), 1);
    });

    test('uses a lower cost for documented B to eight confusion', () {
      const OcrConfusionModel confusionModel = OcrConfusionModel();

      expect(confusionModel.editDistance('B8', '88'), lessThan(1));
    });

    test('records correction-proposed evidence on a corrected candidate', () {
      final DateValidationReport report = validate('EXP 3I/O7/2O27');

      expect(
        report.primaryExpiry?.issues.any(
          (ValidationIssue issue) =>
              issue.code == ValidationIssueCode.correctionProposed,
        ),
        isTrue,
      );
    });

    test('uses a full explicit expiry without a correction', () {
      final DateValidationReport report = validate('EXP 13/01/2027');

      expect(report.primaryExpiry?.correction, isNull);
      expect(report.disposition, ValidationDisposition.accepted);
    });
  });
}
