import 'package:expiro/features/recognition/domain/recognition_result.dart';
import 'package:expiro/features/recognition/domain/recognition_source.dart';
import 'package:expiro/features/scanner/presentation/scanner_recognition_result_card.dart';
import 'package:expiro/features/validation/domain/date_validation_engine.dart';
import 'package:expiro/features/validation/domain/date_validation_request.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('low-confidence result exposes the confirmation save action', (
    WidgetTester tester,
  ) async {
    int tapped = 0;
    final RecognitionResult result = RecognitionResult(
      rawText: 'EXP JUL2027',
      validation: DateValidationEngine().validate(
        DateValidationRequest(
          recognizedText: 'EXP JUL2027',
          referenceDate: DateTime.utc(2026, 7, 31),
          confirmationThreshold: 0.99,
        ),
      ),
      source: RecognitionSource.fake,
      confidence: 0.62,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ScannerRecognitionResultCard(
            result: result,
            isSaving: false,
            onConfirmAndSave: () {
              tapped += 1;
            },
          ),
        ),
      ),
    );

    expect(find.text('Confirm date and add'), findsOneWidget);
    await tester.tap(find.text('Confirm date and add'));
    expect(tapped, 1);
  });
}
