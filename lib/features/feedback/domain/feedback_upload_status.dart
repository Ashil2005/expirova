/// Tracks whether an anonymized correction remains on-device or reached the research endpoint.
enum FeedbackUploadStatus {
  /// Keeps the correction in the local upload queue until explicit sync succeeds.
  queued('queued'),

  /// Marks the correction as acknowledged by the configured backend.
  uploaded('uploaded');

  /// Creates a persistence-safe upload status.
  const FeedbackUploadStatus(this.storageValue);

  /// Stores a durable value that does not depend on enum ordering.
  final String storageValue;

  /// Parses persisted values safely, keeping unknown states private and queued.
  static FeedbackUploadStatus fromStorageValue(String value) {
    return FeedbackUploadStatus.values.firstWhere(
      (FeedbackUploadStatus status) => status.storageValue == value,
      orElse: () => FeedbackUploadStatus.queued,
    );
  }
}
