import 'station_status.dart';

/// Represents a user-paired ESP32-S3 scan station without leaking transport implementation details.
final class ScanStation {
  /// Creates immutable station metadata with UTC timestamps for offline status comparison.
  ScanStation({
    required this.id,
    required this.displayName,
    required this.endpoint,
    required this.status,
    required DateTime pairedAt,
    required DateTime updatedAt,
    DateTime? lastSeenAt,
    this.macAddress,
  }) : pairedAt = pairedAt.toUtc(),
       updatedAt = updatedAt.toUtc(),
       lastSeenAt = lastSeenAt?.toUtc();

  /// Identifies the station's backend and local ownership record.
  final String id;

  /// Stores the aisle-friendly station name chosen during pairing.
  final String displayName;

  /// Stores the base endpoint used for station health and batch metadata.
  final Uri endpoint;

  /// Stores an optional hardware MAC address captured by provisioning.
  final String? macAddress;

  /// Stores the latest known ready, capture, offline, or error state.
  final StationStatus status;

  /// Stores the last backend or station heartbeat time when available.
  final DateTime? lastSeenAt;

  /// Stores when this device paired the station.
  final DateTime pairedAt;

  /// Stores the latest local or remote status update.
  final DateTime updatedAt;

  /// Returns a modified snapshot from a remote health update.
  ScanStation copyWith({
    String? displayName,
    Uri? endpoint,
    String? macAddress,
    StationStatus? status,
    DateTime? lastSeenAt,
    DateTime? updatedAt,
  }) {
    return ScanStation(
      id: id,
      displayName: displayName ?? this.displayName,
      endpoint: endpoint ?? this.endpoint,
      macAddress: macAddress ?? this.macAddress,
      status: status ?? this.status,
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
      pairedAt: pairedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
