import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/network/api_client.dart';
import 'package:expiro/core/network/api_request.dart';
import 'package:expiro/core/network/api_response.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/feedback/data/gateways/fastapi_feedback_upload_gateway.dart';
import 'package:expiro/features/feedback/domain/feedback_upload_status.dart';
import 'package:expiro/features/feedback/domain/training_feedback.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

final class _MockApiClient extends Mock implements ApiClient {}

void main() {
  late _MockApiClient apiClient;
  late FastApiFeedbackUploadGateway gateway;

  setUpAll(() {
    registerFallbackValue(const ApiRequest(method: 'POST', path: '/fallback'));
  });

  setUp(() {
    apiClient = _MockApiClient();
    gateway = FastApiFeedbackUploadGateway(apiClient);
  });

  test(
    'queues anonymized correction metadata and accepts a 202 response',
    () async {
      when(() => apiClient.send(any())).thenAnswer(
        (_) async => const Success<ApiResponse, NetworkFailure>(
          ApiResponse(
            statusCode: 202,
            data: <String, Object?>{},
            headers: <String, List<String>>{},
          ),
        ),
      );

      final result = await gateway.upload(_feedback());
      final ApiRequest request =
          verify(() => apiClient.send(captureAny())).captured.single
              as ApiRequest;

      expect(
        result.fold(onSuccess: (_) => true, onFailure: (_) => false),
        isTrue,
      );
      expect(request.queueWhenOffline, isTrue);
      expect(
        (request.body! as Map<String, Object?>).containsKey('raw_text'),
        isTrue,
      );
    },
  );

  test(
    'maps rejected and failed requests into typed network failures',
    () async {
      when(() => apiClient.send(any())).thenAnswer(
        (_) async => const Success<ApiResponse, NetworkFailure>(
          ApiResponse(
            statusCode: 503,
            data: <String, Object?>{},
            headers: <String, List<String>>{},
          ),
        ),
      );
      final rejected = await gateway.upload(_feedback());
      expect(
        rejected.fold(
          onSuccess: (_) => '',
          onFailure: (failure) => failure.code,
        ),
        'feedback_upload_rejected',
      );

      when(() => apiClient.send(any())).thenAnswer(
        (_) async => const FailureResult<ApiResponse, NetworkFailure>(
          NetworkFailure(message: 'Offline', code: 'offline'),
        ),
      );
      final unavailable = await gateway.upload(_feedback());
      expect(
        unavailable.fold(
          onSuccess: (_) => '',
          onFailure: (failure) => failure.code,
        ),
        'offline',
      );
    },
  );
}

TrainingFeedback _feedback() {
  return TrainingFeedback(
    id: 'feedback-1',
    rawText: 'EXP 31/08/2027',
    suggestedExpiryDate: DateTime.utc(2027, 8, 30),
    confirmedExpiryDate: DateTime.utc(2027, 8, 31),
    barcode: '8901234567890',
    confidence: 0.65,
    status: FeedbackUploadStatus.queued,
    createdAt: DateTime.utc(2026, 7, 31),
    updatedAt: DateTime.utc(2026, 7, 31),
  );
}
