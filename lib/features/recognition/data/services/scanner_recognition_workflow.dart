import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/recognition/domain/expiry_recognition_service.dart';
import 'package:expiro/features/recognition/domain/packaging_template.dart';
import 'package:expiro/features/recognition/domain/packaging_template_repository.dart';
import 'package:expiro/features/recognition/domain/recognition_input.dart';
import 'package:expiro/features/recognition/domain/recognition_preferences.dart';
import 'package:expiro/features/recognition/domain/recognition_result.dart';
import 'package:expiro/features/recognition/domain/scan_frame.dart';

/// Resolves barcode packaging context before returning a final validated recognition result.
final class ScannerRecognitionWorkflow {
  /// Creates a workflow around the unified service and replaceable template repository.
  ScannerRecognitionWorkflow({
    required ExpiryRecognitionService recognitionService,
    required PackagingTemplateRepository templateRepository,
  }) : _recognitionService = recognitionService,
       _templateRepository = templateRepository;

  final ExpiryRecognitionService _recognitionService;
  final PackagingTemplateRepository _templateRepository;

  /// Recognizes a burst, then re-evaluates it with barcode-derived template context when found.
  Future<Result<RecognitionResult, RecognitionFailure>> recognizeBurst({
    required List<ScanFrame> frames,
    required RecognitionPreferences preferences,
  }) async {
    final RecognitionInput initialInput = RecognitionInput(
      frames: frames,
      preferences: preferences,
    );
    final Result<RecognitionResult, RecognitionFailure> initial =
        await _recognitionService.recognize(initialInput);
    return initial.fold(
      onSuccess: (RecognitionResult firstPass) async {
        final String? barcode = firstPass.barcode;
        if (barcode == null || barcode.isEmpty) {
          return Success<RecognitionResult, RecognitionFailure>(firstPass);
        }
        final Result<PackagingTemplate?, StorageFailure> templateResult =
            await _templateRepository.findByBarcode(barcode);
        return templateResult.fold(
          onSuccess: (PackagingTemplate? template) {
            if (template == null) {
              return Success<RecognitionResult, RecognitionFailure>(firstPass);
            }
            return _recognitionService.recognize(
              RecognitionInput(
                frames: frames,
                preferences: preferences,
                barcode: barcode,
                packagingTemplate: template,
              ),
            );
          },
          onFailure: (StorageFailure _) =>
              Success<RecognitionResult, RecognitionFailure>(firstPass),
        );
      },
      onFailure: (RecognitionFailure failure) =>
          FailureResult<RecognitionResult, RecognitionFailure>(failure),
    );
  }
}
