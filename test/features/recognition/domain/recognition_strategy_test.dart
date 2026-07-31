import 'package:expiro/features/recognition/domain/recognition_input.dart';
import 'package:expiro/features/recognition/domain/recognition_mode.dart';
import 'package:expiro/features/recognition/domain/recognition_preferences.dart';
import 'package:expiro/features/recognition/domain/recognition_result.dart';
import 'package:expiro/features/recognition/domain/recognition_route.dart';
import 'package:expiro/features/recognition/domain/recognition_routing_decision.dart';
import 'package:expiro/features/recognition/domain/recognition_source.dart';
import 'package:expiro/features/recognition/domain/recognition_strategy.dart';
import 'package:expiro/features/recognition/domain/scan_frame.dart';
import 'package:expiro/features/validation/domain/date_validation_engine.dart';
import 'package:expiro/features/validation/domain/date_validation_request.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const RecognitionStrategy strategy = RecognitionStrategy();

  group('RecognitionStrategy', () {
    test('keeps image data on-device when cloud consent is disabled', () {
      final RecognitionRoutingDecision decision = strategy.decideInitial(
        input: _input(allowCloud: false),
        isOnline: true,
      );

      expect(decision.route, RecognitionRoute.onDevice);
    });

    test(
      'selects cloud first only when quality-first mode is online and consented',
      () {
        final RecognitionRoutingDecision decision = strategy.decideInitial(
          input: _input(mode: RecognitionMode.cloudPreferred),
          isOnline: true,
        );

        expect(decision.route, RecognitionRoute.cloud);
      },
    );

    test(
      'escalates a low-confidence on-device result when balanced mode permits it',
      () {
        final bool shouldEscalate = strategy.shouldEscalate(
          input: _input(),
          onDeviceResult: _result(confidence: 0.45),
          isOnline: true,
        );

        expect(shouldEscalate, isTrue);
      },
    );

    test(
      'keeps a high-confidence accepted result on-device in balanced mode',
      () {
        final bool shouldEscalate = strategy.shouldEscalate(
          input: _input(),
          onDeviceResult: _result(confidence: 0.95),
          isOnline: true,
        );

        expect(shouldEscalate, isFalse);
      },
    );

    test('never escalates when the user selected on-device-only mode', () {
      final bool shouldEscalate = strategy.shouldEscalate(
        input: _input(mode: RecognitionMode.onDeviceOnly),
        onDeviceResult: _result(confidence: 0.2),
        isOnline: true,
      );

      expect(shouldEscalate, isFalse);
    });
  });
}

RecognitionInput _input({
  RecognitionMode mode = RecognitionMode.balanced,
  bool allowCloud = true,
}) {
  return RecognitionInput(
    frames: <ScanFrame>[
      ScanFrame(
        id: 'frame-1',
        filePath: '/tmp/frame.jpg',
        capturedAt: DateTime.utc(2026, 7, 31),
        sharpness: 0.9,
        glare: 0.02,
      ),
    ],
    preferences: RecognitionPreferences(
      mode: mode,
      allowCloudProcessing: allowCloud,
      cloudEscalationThreshold: 0.78,
      confirmationThreshold: 0.75,
    ),
  );
}

RecognitionResult _result({required double confidence}) {
  const String rawText = 'EXP 31/12/2027';
  return RecognitionResult(
    rawText: rawText,
    validation: DateValidationEngine().validate(
      DateValidationRequest(
        recognizedText: rawText,
        referenceDate: DateTime.utc(2026, 7, 31),
        ocrConfidence: 0.98,
        confirmationThreshold: 0.75,
      ),
    ),
    source: RecognitionSource.onDevice,
    confidence: confidence,
  );
}
