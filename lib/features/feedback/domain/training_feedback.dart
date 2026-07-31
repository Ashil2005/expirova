import 'feedback_upload_status.dart';

/// Represents consented correction evidence without retaining product imagery or identity.
final class TrainingFeedback {
  /// Creates immutable feedback with normalized dates and explicit queue lifecycle state.
  TrainingFeedback({
    required this.id,
    required this.rawText,
    required DateTime confirmedExpiryDate,
    required double confidence,
    required this.status,
    required DateTime createdAt,
    required DateTime updatedAt,
    DateTime? suggestedExpiryDate,
    this.barcode,
  }) : confirmedExpiryDate = confirmedExpiryDate.toUtc(),
       suggestedExpiryDate = suggestedExpiryDate?.toUtc(),
       confidence = confidence.clamp(0.0, 1.0).toDouble(),
       createdAt = createdAt.toUtc(),
       updatedAt = updatedAt.toUtc();

  /// Identifies one feedback record without exposing user identity.
  final String id;

  /// Stores OCR text needed to learn confusion patterns, excluding the original image.
  final String rawText;

  /// Stores the optional model-proposed date for disagreement evaluation.
  final DateTime? suggestedExpiryDate;

  /// Stores the date the user explicitly confirmed or corrected.
  final DateTime confirmedExpiryDate;

  /// Stores a product barcode only when available for packaging-template learning.
  final String? barcode;

  /// Stores the recognition confidence that led to review.
  final double confidence;

  /// Tracks whether this local record still awaits a successful consented upload.
  final FeedbackUploadStatus status;

  /// Stores the creation time for deterministic queue ordering.
  final DateTime createdAt;

  /// Stores the latest upload-state transition time.
  final DateTime updatedAt;

  /// Returns a modified lifecycle state without mutating user-provided evidence.
  TrainingFeedback copyWith({
    FeedbackUploadStatus? status,
    DateTime? updatedAt,
  }) {
    return TrainingFeedback(
      id: id,
      rawText: rawText,
      suggestedExpiryDate: suggestedExpiryDate,
      confirmedExpiryDate: confirmedExpiryDate,
      barcode: barcode,
      confidence: confidence,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
