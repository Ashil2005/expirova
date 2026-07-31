import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/feedback/data/local/drift_feedback_local_data_source.dart';
import 'package:expiro/features/feedback/domain/feedback_repository.dart';
import 'package:expiro/features/feedback/domain/feedback_upload_status.dart';
import 'package:expiro/features/feedback/domain/training_feedback.dart';

/// Implements the feedback queue contract and maps local failures into typed results.
final class DriftFeedbackRepository implements FeedbackRepository {
  /// Creates a repository with a replaceable local source for focused unit tests.
  DriftFeedbackRepository(this._localDataSource);

  final DriftFeedbackLocalDataSource _localDataSource;

  @override
  Future<Result<List<TrainingFeedback>, StorageFailure>> readQueued() async {
    try {
      return Success<List<TrainingFeedback>, StorageFailure>(
        await _localDataSource.fetchQueued(),
      );
    } on Object {
      return const FailureResult<List<TrainingFeedback>, StorageFailure>(
        StorageFailure(
          message: 'Queued feedback could not be loaded.',
          code: 'feedback_queue_read_failed',
        ),
      );
    }
  }

  @override
  Future<Result<void, StorageFailure>> save(TrainingFeedback feedback) async {
    try {
      await _localDataSource.upsert(feedback);
      return const Success<void, StorageFailure>(null);
    } on Object {
      return const FailureResult<void, StorageFailure>(
        StorageFailure(
          message: 'The correction could not be queued locally.',
          code: 'feedback_save_failed',
        ),
      );
    }
  }

  @override
  Future<Result<void, StorageFailure>> updateStatus({
    required String id,
    required FeedbackUploadStatus status,
    required DateTime updatedAt,
  }) async {
    try {
      await _localDataSource.updateStatus(
        id: id,
        status: status,
        updatedAt: updatedAt,
      );
      return const Success<void, StorageFailure>(null);
    } on Object {
      return const FailureResult<void, StorageFailure>(
        StorageFailure(
          message: 'Feedback upload state could not be saved.',
          code: 'feedback_status_failed',
        ),
      );
    }
  }

  @override
  Stream<Result<List<TrainingFeedback>, StorageFailure>> watchAll() async* {
    try {
      await for (final List<TrainingFeedback> feedback
          in _localDataSource.watchAll()) {
        yield Success<List<TrainingFeedback>, StorageFailure>(feedback);
      }
    } on Object {
      yield const FailureResult<List<TrainingFeedback>, StorageFailure>(
        StorageFailure(
          message: 'Feedback queue updates are temporarily unavailable.',
          code: 'feedback_watch_failed',
        ),
      );
    }
  }
}
