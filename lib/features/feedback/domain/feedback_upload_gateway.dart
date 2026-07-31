import '../../../core/errors/failure.dart';
import '../../../core/result/result.dart';
import 'training_feedback.dart';

/// Uploads consented correction metadata without exposing a transport implementation to domain code.
abstract interface class FeedbackUploadGateway {
  /// Sends one anonymized correction record to the configured research endpoint.
  Future<Result<void, NetworkFailure>> upload(TrainingFeedback feedback);
}
