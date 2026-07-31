/// Identifies the recognition path that supplied the final evidence shown to the user.
enum RecognitionSource {
  /// Indicates fast on-device barcode and text recognition.
  onDevice,

  /// Indicates backend enhancement, region detection, OCR, and validation assistance.
  cloud,

  /// Indicates a deterministic local fake used when model binaries or services are absent.
  fake,
}
