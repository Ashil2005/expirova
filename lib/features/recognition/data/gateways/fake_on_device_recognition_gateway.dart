import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/recognition/data/gateways/on_device_recognition_gateway.dart';
import 'package:expiro/features/recognition/domain/recognition_input.dart';
import 'package:expiro/features/recognition/domain/recognition_result.dart';
import 'package:expiro/features/recognition/domain/recognition_source.dart';
import 'package:expiro/features/validation/domain/date_validation_engine.dart';
import 'package:expiro/features/validation/domain/date_validation_request.dart';

/// Supplies deterministic, realistic local OCR evidence when native ML models are unavailable.
final class FakeOnDeviceRecognitionGateway
    implements OnDeviceRecognitionGateway {
  /// Creates the fake with injectable validation and time for stable tests and demos.
  FakeOnDeviceRecognitionGateway({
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
    final double confidence = input.averageQuality < 0.45 ? 0.57 : 0.82;
    const String rawText = 'MFG 01/01/2026\nEXP 31/12/2027\nLOT EX-2407';
    return Success<RecognitionResult, RecognitionFailure>(
      RecognitionResult(
        barcode: input.barcode ?? '8901234567890',
        rawText: rawText,
        validation: _validationEngine.validate(
          DateValidationRequest(
            recognizedText: rawText,
            referenceDate: _now().toUtc(),
            ocrConfidence: confidence,
            confirmationThreshold: input.preferences.confirmationThreshold,
            expectedFormats:
                input.packagingTemplate?.expectedFormats ?? const [],
          ),
        ),
        source: RecognitionSource.fake,
        confidence: confidence,
        templateId: input.packagingTemplate?.id,
        guidance: input.averageQuality < 0.45
            ? const <String>['Hold steady and move closer for a sharper label.']
            : const <String>[
                'Expiry label recovered from the local fast path.',
              ],
      ),
    );
  }
}
