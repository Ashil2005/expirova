/// Identifies the implementation path selected for one recognition attempt.
enum RecognitionRoute {
  /// Runs locally without transmitting image content.
  onDevice,

  /// Runs the backend heavy path after explicit consent and connectivity checks.
  cloud,
}
