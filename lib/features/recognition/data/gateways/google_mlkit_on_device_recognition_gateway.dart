import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/recognition/data/gateways/on_device_recognition_gateway.dart';
import 'package:expiro/features/recognition/domain/recognition_input.dart';
import 'package:expiro/features/recognition/domain/recognition_result.dart';
import 'package:expiro/features/recognition/domain/recognition_source.dart';
import 'package:expiro/features/validation/domain/date_validation_engine.dart';
import 'package:expiro/features/validation/domain/date_validation_request.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart'
    as barcode_ml;
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart'
    as text_ml;

/// Uses mobile ML Kit for a private fast path before optional cloud escalation.
final class GoogleMlKitOnDeviceRecognitionGateway
    implements OnDeviceRecognitionGateway {
  /// Creates the adapter with injectable detectors and pure validation collaborators.
  GoogleMlKitOnDeviceRecognitionGateway({
    required barcode_ml.BarcodeScanner barcodeScanner,
    required text_ml.TextRecognizer textRecognizer,
    DateValidationEngine? validationEngine,
    DateTime Function()? now,
  }) : _barcodeScanner = barcodeScanner,
       _textRecognizer = textRecognizer,
       _validationEngine = validationEngine ?? DateValidationEngine(),
       _now = now ?? DateTime.now;

  final barcode_ml.BarcodeScanner _barcodeScanner;
  final text_ml.TextRecognizer _textRecognizer;
  final DateValidationEngine _validationEngine;
  final DateTime Function() _now;

  @override
  Future<Result<RecognitionResult, RecognitionFailure>> recognize(
    RecognitionInput input,
  ) async {
    try {
      final List<String> barcodeValues = <String>[];
      final List<String> recognizedTexts = <String>[];
      for (final frame in input.frames) {
        final barcode_ml.InputImage image = barcode_ml.InputImage.fromFilePath(
          frame.filePath,
        );
        final List<barcode_ml.Barcode> barcodes = await _barcodeScanner
            .processImage(image);
        barcodeValues.addAll(
          barcodes
              .map((barcode_ml.Barcode barcode) => barcode.rawValue)
              .whereType<String>()
              .where((String value) => value.isNotEmpty),
        );
        final text_ml.RecognizedText text = await _textRecognizer.processImage(
          text_ml.InputImage.fromFilePath(frame.filePath),
        );
        if (text.text.trim().isNotEmpty) {
          recognizedTexts.add(text.text);
        }
      }

      final String rawText = _fuseText(recognizedTexts);
      final double upstreamConfidence = _upstreamConfidence(
        input: input,
        recognizedFrameCount: recognizedTexts.length,
      );
      final validation = _validationEngine.validate(
        DateValidationRequest(
          recognizedText: rawText,
          referenceDate: _now().toUtc(),
          ocrConfidence: upstreamConfidence,
          confirmationThreshold: input.preferences.confirmationThreshold,
          expectedFormats: input.packagingTemplate?.expectedFormats ?? const [],
        ),
      );
      return Success<RecognitionResult, RecognitionFailure>(
        RecognitionResult(
          barcode: input.barcode ?? _mostCommon(barcodeValues),
          rawText: rawText,
          validation: validation,
          source: RecognitionSource.onDevice,
          confidence: (validation.confidence * 0.8 + upstreamConfidence * 0.2)
              .clamp(0.0, 1.0)
              .toDouble(),
          templateId: input.packagingTemplate?.id,
          guidance: _guidanceFor(input, recognizedTexts.length),
        ),
      );
    } on Object {
      return const FailureResult<RecognitionResult, RecognitionFailure>(
        RecognitionFailure(
          message: 'On-device text recognition could not complete.',
          code: 'on_device_recognition_failed',
        ),
      );
    }
  }

  /// Releases native ML Kit resources once this gateway leaves the provider scope.
  Future<void> dispose() async {
    await _barcodeScanner.close();
    await _textRecognizer.close();
  }

  String _fuseText(List<String> texts) {
    final Map<String, int> occurrences = <String, int>{};
    final List<String> orderedLines = <String>[];
    for (final String text in texts) {
      for (final String line in text.split('\n')) {
        final String normalized = line.trim();
        if (normalized.isEmpty) {
          continue;
        }
        occurrences[normalized] = (occurrences[normalized] ?? 0) + 1;
        if (!orderedLines.contains(normalized)) {
          orderedLines.add(normalized);
        }
      }
    }
    orderedLines.sort((String left, String right) {
      return (occurrences[right] ?? 0).compareTo(occurrences[left] ?? 0);
    });
    return orderedLines.join('\n');
  }

  String? _mostCommon(List<String> values) {
    if (values.isEmpty) {
      return null;
    }
    final Map<String, int> occurrences = <String, int>{};
    for (final String value in values) {
      occurrences[value] = (occurrences[value] ?? 0) + 1;
    }
    return occurrences.entries.reduce((left, right) {
      return left.value >= right.value ? left : right;
    }).key;
  }

  double _upstreamConfidence({
    required RecognitionInput input,
    required int recognizedFrameCount,
  }) {
    if (input.frames.isEmpty) {
      return 0.0;
    }
    final double coverage = recognizedFrameCount / input.frames.length;
    return (input.averageQuality * 0.55 + coverage * 0.45)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  List<String> _guidanceFor(RecognitionInput input, int recognizedFrameCount) {
    if (input.averageQuality < 0.35) {
      return const <String>['Hold steady and move closer to the expiry label.'];
    }
    if (recognizedFrameCount < input.frames.length ~/ 2) {
      return const <String>[
        'Glare or blur detected; tilt the package slightly.',
      ];
    }
    return const <String>['Local OCR completed; checking confidence.'];
  }
}
