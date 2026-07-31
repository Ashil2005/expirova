import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/network/fake_network_connectivity.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/recognition/data/gateways/cloud_recognition_gateway.dart';
import 'package:expiro/features/recognition/data/gateways/on_device_recognition_gateway.dart';
import 'package:expiro/features/recognition/data/services/dual_path_expiry_recognition_service.dart';
import 'package:expiro/features/recognition/domain/recognition_input.dart';
import 'package:expiro/features/recognition/domain/recognition_mode.dart';
import 'package:expiro/features/recognition/domain/recognition_preferences.dart';
import 'package:expiro/features/recognition/domain/recognition_result.dart';
import 'package:expiro/features/recognition/domain/recognition_source.dart';
import 'package:expiro/features/recognition/domain/scan_frame.dart';
import 'package:expiro/features/validation/domain/date_validation_engine.dart';
import 'package:expiro/features/validation/domain/date_validation_request.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DualPathExpiryRecognitionService', () {
    test('escalates a weak local result to the cloud result', () async {
      final FakeNetworkConnectivity connectivity = FakeNetworkConnectivity();
      final _OnDeviceGateway local = _OnDeviceGateway(_result(0.42));
      final _CloudGateway cloud = _CloudGateway(_result(0.96));
      final DualPathExpiryRecognitionService service =
          DualPathExpiryRecognitionService(
            onDeviceGateway: local,
            cloudGateway: cloud,
            connectivity: connectivity,
          );

      final Result<RecognitionResult, RecognitionFailure> result = await service
          .recognize(_input());

      expect(
        result.fold(
          onSuccess: (value) => value.confidence,
          onFailure: (_) => 0.0,
        ),
        0.96,
      );
      expect(local.calls, 1);
      expect(cloud.calls, 1);
      await connectivity.dispose();
    });

    test(
      'falls back to the local result when cloud enhancement fails',
      () async {
        final FakeNetworkConnectivity connectivity = FakeNetworkConnectivity();
        final _OnDeviceGateway local = _OnDeviceGateway(_result(0.42));
        final _CloudGateway cloud = _CloudGateway.failure();
        final DualPathExpiryRecognitionService service =
            DualPathExpiryRecognitionService(
              onDeviceGateway: local,
              cloudGateway: cloud,
              connectivity: connectivity,
            );

        final Result<RecognitionResult, RecognitionFailure> result =
            await service.recognize(_input());

        expect(
          result.fold(
            onSuccess: (value) => value.confidence,
            onFailure: (_) => 0.0,
          ),
          0.42,
        );
        expect(cloud.calls, 1);
        await connectivity.dispose();
      },
    );

    test('uses cloud first for a consented quality-first preference', () async {
      final FakeNetworkConnectivity connectivity = FakeNetworkConnectivity();
      final _OnDeviceGateway local = _OnDeviceGateway(_result(0.8));
      final _CloudGateway cloud = _CloudGateway(_result(0.96));
      final DualPathExpiryRecognitionService service =
          DualPathExpiryRecognitionService(
            onDeviceGateway: local,
            cloudGateway: cloud,
            connectivity: connectivity,
          );

      final Result<RecognitionResult, RecognitionFailure> result = await service
          .recognize(_input(mode: RecognitionMode.cloudPreferred));

      expect(
        result.fold(onSuccess: (value) => value.source, onFailure: (_) => null),
        RecognitionSource.cloud,
      );
      expect(local.calls, 0);
      expect(cloud.calls, 1);
      await connectivity.dispose();
    });
  });
}

RecognitionInput _input({RecognitionMode mode = RecognitionMode.balanced}) {
  return RecognitionInput(
    frames: <ScanFrame>[
      ScanFrame(
        id: 'frame-1',
        filePath: '/tmp/frame.jpg',
        capturedAt: DateTime.utc(2026, 7, 31),
        sharpness: 0.9,
        glare: 0.0,
      ),
    ],
    preferences: RecognitionPreferences(
      mode: mode,
      allowCloudProcessing: true,
      cloudEscalationThreshold: 0.78,
      confirmationThreshold: 0.75,
    ),
  );
}

RecognitionResult _result(double confidence) {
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
    source: confidence > 0.9
        ? RecognitionSource.cloud
        : RecognitionSource.onDevice,
    confidence: confidence,
  );
}

final class _OnDeviceGateway implements OnDeviceRecognitionGateway {
  _OnDeviceGateway(this._result);

  final RecognitionResult _result;
  int calls = 0;

  @override
  Future<Result<RecognitionResult, RecognitionFailure>> recognize(
    RecognitionInput input,
  ) async {
    calls += 1;
    return Success<RecognitionResult, RecognitionFailure>(_result);
  }
}

final class _CloudGateway implements CloudRecognitionGateway {
  _CloudGateway(this._result) : _failure = null;

  _CloudGateway.failure()
    : _result = null,
      _failure = const RecognitionFailure(
        message: 'Cloud unavailable',
        code: 'cloud_unavailable',
      );

  final RecognitionResult? _result;
  final RecognitionFailure? _failure;
  int calls = 0;

  @override
  Future<Result<RecognitionResult, RecognitionFailure>> recognize(
    RecognitionInput input,
  ) async {
    calls += 1;
    final RecognitionFailure? failure = _failure;
    if (failure != null) {
      return FailureResult<RecognitionResult, RecognitionFailure>(failure);
    }
    return Success<RecognitionResult, RecognitionFailure>(_result!);
  }
}
