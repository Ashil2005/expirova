import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/network/api_client.dart';
import 'package:expiro/core/network/api_request.dart';
import 'package:expiro/core/network/api_response.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/feedback/domain/feedback_upload_gateway.dart';
import 'package:expiro/features/feedback/domain/training_feedback.dart';

/// Sends anonymized correction evidence to the documented FastAPI feedback endpoint.
final class FastApiFeedbackUploadGateway implements FeedbackUploadGateway {
  /// Creates an upload gateway around the shared retrying and offline-aware API client.
  FastApiFeedbackUploadGateway(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<Result<void, NetworkFailure>> upload(TrainingFeedback feedback) async {
    final Result<ApiResponse, NetworkFailure> response = await _apiClient.send(
      ApiRequest(
        method: 'POST',
        path: '/v1/feedback/date-corrections',
        queueWhenOffline: true,
        body: <String, Object?>{
          'raw_text': feedback.rawText,
          'suggested_expiry': feedback.suggestedExpiryDate?.toIso8601String(),
          'confirmed_expiry': feedback.confirmedExpiryDate.toIso8601String(),
          'barcode': feedback.barcode,
          'confidence': feedback.confidence,
        },
      ),
    );
    return response.fold(
      onSuccess: (ApiResponse value) {
        if (value.statusCode >= 200 && value.statusCode < 300) {
          return const Success<void, NetworkFailure>(null);
        }
        return FailureResult<void, NetworkFailure>(
          NetworkFailure(
            message: 'The research service did not accept this correction yet.',
            code: 'feedback_upload_rejected',
            isRetryable: value.statusCode >= 500,
          ),
        );
      },
      onFailure: (NetworkFailure failure) =>
          FailureResult<void, NetworkFailure>(failure),
    );
  }
}
