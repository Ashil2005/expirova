import 'package:expiro/core/database/app_database.dart';
import 'package:expiro/features/feedback/domain/feedback_upload_status.dart';
import 'package:expiro/features/feedback/domain/training_feedback.dart';

/// Maps training-feedback evidence to local rows without exposing raw database maps upward.
final class DriftFeedbackLocalDataSource {
  /// Creates a feedback source around the application's durable local authority.
  DriftFeedbackLocalDataSource(this._database);

  final AppDatabase _database;

  /// Watches all records whenever a correction or upload-state transition occurs.
  Stream<List<TrainingFeedback>> watchAll() async* {
    yield await fetchAll();
    await for (final void _ in _database.feedbackChanges) {
      yield await fetchAll();
    }
  }

  /// Reads records in creation order for consistent review and upload behavior.
  Future<List<TrainingFeedback>> fetchAll() async {
    final List<Map<String, Object?>> rows = await _database.readFeedbackRows();
    return rows.map(_toDomain).toList(growable: false);
  }

  /// Reads only feedback that has not yet reached the remote endpoint.
  Future<List<TrainingFeedback>> fetchQueued() async {
    return (await fetchAll())
        .where(
          (TrainingFeedback feedback) =>
              feedback.status == FeedbackUploadStatus.queued,
        )
        .toList(growable: false);
  }

  /// Saves a newly consented correction without writing any source image bytes.
  Future<void> upsert(TrainingFeedback feedback) {
    return _database.upsertFeedbackRow(<String, Object?>{
      'id': feedback.id,
      'raw_text': feedback.rawText,
      'suggested_expiry_at':
          feedback.suggestedExpiryDate?.millisecondsSinceEpoch,
      'confirmed_expiry_at':
          feedback.confirmedExpiryDate.millisecondsSinceEpoch,
      'barcode': feedback.barcode,
      'confidence': feedback.confidence,
      'status': feedback.status.storageValue,
      'created_at': feedback.createdAt.millisecondsSinceEpoch,
      'updated_at': feedback.updatedAt.millisecondsSinceEpoch,
    });
  }

  /// Rewrites only upload lifecycle fields while preserving user-provided correction evidence.
  Future<void> updateStatus({
    required String id,
    required FeedbackUploadStatus status,
    required DateTime updatedAt,
  }) async {
    final TrainingFeedback? matching = (await fetchAll())
        .cast<TrainingFeedback?>()
        .firstWhere(
          (TrainingFeedback? feedback) => feedback?.id == id,
          orElse: () => null,
        );
    if (matching == null) {
      return;
    }
    await upsert(matching.copyWith(status: status, updatedAt: updatedAt));
  }

  TrainingFeedback _toDomain(Map<String, Object?> row) {
    return TrainingFeedback(
      id: row['id']! as String,
      rawText: row['raw_text']! as String,
      suggestedExpiryDate: _dateOrNull(row['suggested_expiry_at']),
      confirmedExpiryDate: DateTime.fromMillisecondsSinceEpoch(
        row['confirmed_expiry_at']! as int,
        isUtc: true,
      ),
      barcode: row['barcode'] as String?,
      confidence: (row['confidence']! as num).toDouble(),
      status: FeedbackUploadStatus.fromStorageValue(row['status']! as String),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row['created_at']! as int,
        isUtc: true,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        row['updated_at']! as int,
        isUtc: true,
      ),
    );
  }

  DateTime? _dateOrNull(Object? value) {
    if (value is! int) {
      return null;
    }
    return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
  }
}
