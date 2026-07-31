/// Represents a recovered product result received from an ESP32 fixed scan-station batch.
final class StationBatchResult {
  /// Creates an immutable station result with UTC timestamps and calibrated confidence.
  StationBatchResult({
    required this.id,
    required this.stationId,
    required this.productName,
    required double confidence,
    required DateTime receivedAt,
    DateTime? expiryDate,
    this.barcode,
  }) : confidence = confidence.clamp(0.0, 1.0).toDouble(),
       receivedAt = receivedAt.toUtc(),
       expiryDate = expiryDate?.toUtc();

  /// Identifies one station-issued scan result for deduplication.
  final String id;

  /// Associates this result with a paired station.
  final String stationId;

  /// Stores an optional product barcode received from the station or backend.
  final String? barcode;

  /// Stores a readable product label for operator review.
  final String productName;

  /// Stores the optional validated expiry date supplied by the recognition pipeline.
  final DateTime? expiryDate;

  /// Stores the reported confidence for batch-review decisions.
  final double confidence;

  /// Stores when the station result reached the local device.
  final DateTime receivedAt;
}
