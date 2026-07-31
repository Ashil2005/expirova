import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/feedback/domain/feedback_repository.dart';
import 'package:expiro/features/feedback/domain/feedback_upload_gateway.dart';
import 'package:expiro/features/feedback/domain/feedback_upload_status.dart';
import 'package:expiro/features/feedback/domain/training_feedback.dart';

/// Summarizes a consented feedback upload attempt without exposing transport details to UI.
final class FeedbackFlushSummary {
  /// Creates an immutable outcome for a batch upload action.
  const FeedbackFlushSummary({
    required this.uploadedCount,
    required this.remainingCount,
  });

  /// Counts corrections acknowledged by the remote endpoint in this attempt.
  final int uploadedCount;

  /// Counts corrections still stored locally for a later retry.
  final int remainingCount;
}

/// Coordinates durable feedback capture and explicit anonymized upload attempts.
final class FeedbackQueueService {
  /// Creates a queue service around explicit repository and remote gateway boundaries.
  FeedbackQueueService({
    required FeedbackRepository repository,
    required FeedbackUploadGateway uploadGateway,
  }) : _repository = repository,
       _uploadGateway = uploadGateway;

  final FeedbackRepository _repository;
  final FeedbackUploadGateway _uploadGateway;

  /// Captures user-confirmed evidence locally without sending it until a later queue flush.
  Future<Result<TrainingFeedback, Failure>> capture({
    required String rawText,
    required DateTime confirmedExpiryDate,
    required double confidence,
    required DateTime now,
    DateTime? suggestedExpiryDate,
    String? barcode,
  }) async {
    final DateTime createdAt = now.toUtc();
    final TrainingFeedback feedback = TrainingFeedback(
      id: 'feedback-${createdAt.microsecondsSinceEpoch}',
      rawText: rawText,
      suggestedExpiryDate: suggestedExpiryDate,
      confirmedExpiryDate: confirmedExpiryDate,
      barcode: barcode,
      confidence: confidence,
      status: FeedbackUploadStatus.queued,
      createdAt: createdAt,
      updatedAt: createdAt,
    );
    final Result<void, StorageFailure> saved = await _repository.save(feedback);
    return saved.fold(
      onSuccess: (void _) => Success<TrainingFeedback, Failure>(feedback),
      onFailure: (StorageFailure failure) =>
          FailureResult<TrainingFeedback, Failure>(failure),
    );
  }

  /// Uploads queued corrections and retains any failed record for a future attempt.
  Future<Result<FeedbackFlushSummary, Failure>> flush(DateTime now) async {
    final Result<List<TrainingFeedback>, StorageFailure> queue =
        await _repository.readQueued();
    return await queue.fold(
      onSuccess: (List<TrainingFeedback> feedback) async {
        int uploadedCount = 0;
        for (final TrainingFeedback entry in feedback) {
          final Result<void, NetworkFailure> upload = await _uploadGateway
              .upload(entry);
          final Failure? uploadFailure = upload.fold(
            onSuccess: (void _) => null,
            onFailure: (NetworkFailure failure) => failure,
          );
          if (uploadFailure != null) {
            return FailureResult<FeedbackFlushSummary, Failure>(uploadFailure);
          }
          final Result<void, StorageFailure> updated = await _repository
              .updateStatus(
                id: entry.id,
                status: FeedbackUploadStatus.uploaded,
                updatedAt: now,
              );
          final StorageFailure? storageFailure = updated.fold(
            onSuccess: (void _) => null,
            onFailure: (StorageFailure failure) => failure,
          );
          if (storageFailure != null) {
            return FailureResult<FeedbackFlushSummary, Failure>(storageFailure);
          }
          uploadedCount += 1;
        }
        return Success<FeedbackFlushSummary, Failure>(
          FeedbackFlushSummary(
            uploadedCount: uploadedCount,
            remainingCount: feedback.length - uploadedCount,
          ),
        );
      },
      onFailure: (StorageFailure failure) =>
          FailureResult<FeedbackFlushSummary, Failure>(failure),
    );
  }
}
