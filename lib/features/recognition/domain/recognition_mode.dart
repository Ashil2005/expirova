/// Chooses the preferred recognition balance between privacy, speed, and recovery quality.
enum RecognitionMode {
  /// Uses on-device OCR only, including when a backend is reachable.
  onDeviceOnly,

  /// Starts on-device and escalates only when evidence is weak enough to justify it.
  balanced,

  /// Uses the backend heavy path whenever the caller permits it and it is reachable.
  cloudPreferred,
}
