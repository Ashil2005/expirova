import 'dart:io';

import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/network/api_client.dart';
import 'package:expiro/core/network/api_request.dart';
import 'package:expiro/core/network/api_response.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/recognition/data/gateways/fastapi_cloud_recognition_gateway.dart';
import 'package:expiro/features/recognition/domain/recognition_input.dart';
import 'package:expiro/features/recognition/domain/recognition_mode.dart';
import 'package:expiro/features/recognition/domain/recognition_preferences.dart';
import 'package:expiro/features/recognition/domain/recognition_result.dart';
import 'package:expiro/features/recognition/domain/scan_frame.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

final class _MockApiClient extends Mock implements ApiClient {}

void main() {
  late _MockApiClient apiClient;
  late File frame;
  late FastApiCloudRecognitionGateway gateway;

  setUpAll(() {
    registerFallbackValue(const ApiRequest(method: 'POST', path: '/fallback'));
  });

  setUp(() async {
    apiClient = _MockApiClient();
    frame = File(
      '${Directory.systemTemp.path}/expiro-cloud-gateway-${DateTime.now().microsecondsSinceEpoch}.jpg',
    );
    await frame.writeAsBytes(<int>[1, 2, 3, 4]);
    gateway = FastApiCloudRecognitionGateway(
      apiClient: apiClient,
      now: () => DateTime.utc(2026, 7, 31),
    );
  });

  tearDown(() async {
    if (await frame.exists()) {
      await frame.delete();
    }
  });

  test(
    'encodes frames and revalidates a successful cloud response locally',
    () async {
      when(() => apiClient.send(any())).thenAnswer(
        (_) async => const Success<ApiResponse, NetworkFailure>(
          ApiResponse(
            statusCode: 200,
            data: <String, Object?>{
              'barcode': '8901234567890',
              'raw_text': 'MFG 12/2025 EXP 31/08/2027',
              'confidence': 0.91,
            },
            headers: <String, List<String>>{},
          ),
        ),
      );

      final result = await gateway.recognize(_input(frame.path));
      final ApiRequest request =
          verify(() => apiClient.send(captureAny())).captured.single
              as ApiRequest;

      expect(
        result.fold(
          onSuccess: (RecognitionResult value) => value.expiryDate,
          onFailure: (_) => null,
        ),
        DateTime.utc(2027, 8, 31),
      );
      expect(request.path, '/v1/recognition/expiry');
      expect((request.body! as Map<String, Object?>)['frames'], isNotEmpty);
    },
  );

  test(
    'returns typed failures for malformed and unavailable cloud responses',
    () async {
      when(() => apiClient.send(any())).thenAnswer(
        (_) async => const Success<ApiResponse, NetworkFailure>(
          ApiResponse(
            statusCode: 200,
            data: <String, Object?>{'confidence': 0.9},
            headers: <String, List<String>>{},
          ),
        ),
      );

      final malformed = await gateway.recognize(_input(frame.path));
      expect(
        malformed.fold(
          onSuccess: (_) => '',
          onFailure: (failure) => failure.code,
        ),
        'cloud_no_text',
      );

      when(() => apiClient.send(any())).thenAnswer(
        (_) async => const FailureResult<ApiResponse, NetworkFailure>(
          NetworkFailure(message: 'Offline', code: 'offline'),
        ),
      );
      final unavailable = await gateway.recognize(_input(frame.path));
      expect(
        unavailable.fold(
          onSuccess: (_) => '',
          onFailure: (failure) => failure.code,
        ),
        'offline',
      );
    },
  );

  test('maps unreadable frame paths into a preparation failure', () async {
    final result = await gateway.recognize(
      _input('${Directory.systemTemp.path}/missing-expiro-frame.jpg'),
    );

    expect(
      result.fold(onSuccess: (_) => '', onFailure: (failure) => failure.code),
      'cloud_frame_encoding_failed',
    );
  });
}

RecognitionInput _input(String path) {
  return RecognitionInput(
    barcode: '8901234567890',
    frames: <ScanFrame>[
      ScanFrame(
        id: 'frame-1',
        filePath: path,
        capturedAt: DateTime.utc(2026, 7, 31),
        sharpness: 0.9,
        glare: 0.1,
      ),
    ],
    preferences: RecognitionPreferences(
      mode: RecognitionMode.balanced,
      allowCloudProcessing: true,
      cloudEscalationThreshold: 0.78,
      confirmationThreshold: 0.75,
    ),
  );
}
