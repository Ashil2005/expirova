import '../../../core/errors/failure.dart';
import '../../../core/result/result.dart';
import 'feedback_upload_status.dart';
import 'training_feedback.dart';

/// Declares durable correction evidence operations without exposing local database details.
abstract interface class FeedbackRepository {
  /// Streams all feedback records so queue state remains visible while offline.
  Stream<Result<List<TrainingFeedback>, StorageFailure>> watchAll();

  /// Reads only records still eligible for consented upload.
  Future<Result<List<TrainingFeedback>, StorageFailure>> readQueued();

  /// Adds correction evidence before any network request is attempted.
  Future<Result<void, StorageFailure>> save(TrainingFeedback feedback);

  /// Updates the durable upload state after a confirmed server response.
  Future<Result<void, StorageFailure>> updateStatus({
    required String id,
    required FeedbackUploadStatus status,
    required DateTime updatedAt,
  });
}
