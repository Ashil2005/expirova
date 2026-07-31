import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/recognition/data/services/scanner_recognition_workflow.dart';
import 'package:expiro/features/recognition/domain/recognition_preferences.dart';
import 'package:expiro/features/recognition/domain/recognition_result.dart';
import 'package:expiro/features/recognition/domain/scan_frame.dart';
import 'package:expiro/features/scanner/presentation/multi_frame_camera_capture_controller.dart';

/// Keeps camera burst capture and recognition composition testable outside the scanner widget state.
final class ScannerBurstRecognizer {
  /// Prevents instantiation because burst recovery is a stateless workflow operation.
  const ScannerBurstRecognizer._();

  /// Captures a burst and forwards it to the configured barcode-aware recognition workflow.
  static Future<Result<RecognitionResult, RecognitionFailure>> recognize({
    required MultiFrameCameraCaptureController camera,
    required ScannerRecognitionWorkflow workflow,
    required RecognitionPreferences preferences,
  }) async {
    final Result<List<ScanFrame>, RecognitionFailure> captured = await camera
        .captureBurst();
    return captured.fold(
      onSuccess: (List<ScanFrame> frames) {
        return workflow.recognizeBurst(
          frames: frames,
          preferences: preferences,
        );
      },
      onFailure: (RecognitionFailure failure) {
        return FailureResult<RecognitionResult, RecognitionFailure>(failure);
      },
    );
  }
}
