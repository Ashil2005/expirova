import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/recognition/data/gateways/cloud_recognition_gateway.dart';
import 'package:expiro/features/recognition/domain/recognition_input.dart';
import 'package:expiro/features/recognition/domain/recognition_result.dart';
import 'package:expiro/features/recognition/domain/recognition_source.dart';
import 'package:expiro/features/validation/domain/date_validation_engine.dart';
import 'package:expiro/features/validation/domain/date_validation_request.dart';

/// Supplies deterministic enhanced-recognition output while the FastAPI service is unavailable.
final class FakeCloudRecognitionGateway implements CloudRecognitionGateway {
  /// Creates the fake with injectable validation and time for reproducible development flows.
  FakeCloudRecognitionGateway({
    DateValidationEngine? validationEngine,
    DateTime Function()? now,
  }) : _validationEngine = validationEngine ?? DateValidationEngine(),
       _now = now ?? DateTime.now;

  final DateValidationEngine _validationEngine;
  final DateTime Function() _now;

  @override
  Future<Result<RecognitionResult, RecognitionFailure>> recognize(
    RecognitionInput input,
  ) async {
    const String rawText =
        'MFG: 01.01.2026\nBEST BEFORE: 31.12.2027\nB.NO: EX-2407';
    return Success<RecognitionResult, RecognitionFailure>(
      RecognitionResult(
        barcode: input.barcode ?? '8901234567890',
        rawText: rawText,
        validation: _validationEngine.validate(
          DateValidationRequest(
            recognizedText: rawText,
            referenceDate: _now().toUtc(),
            ocrConfidence: 0.96,
            confirmationThreshold: input.preferences.confirmationThreshold,
            expectedFormats:
                input.packagingTemplate?.expectedFormats ?? const [],
          ),
        ),
        source: RecognitionSource.fake,
        confidence: 0.96,
        templateId: input.packagingTemplate?.id,
        guidance: const <String>[
          'Enhanced multi-frame recovery completed with high confidence.',
        ],
      ),
    );
  }
}
