/// Identifies the last known operating state reported by a paired scan station.
enum StationStatus {
  /// Indicates the station has not checked in recently.
  offline('offline'),

  /// Indicates the station is ready for its next product.
  idle('idle'),

  /// Indicates the station is capturing or posting a batch frame.
  capturing('capturing'),

  /// Indicates the station reported a recoverable hardware or network issue.
  error('error');

  /// Creates a persistence-safe status value.
  const StationStatus(this.storageValue);

  /// Stores a durable status string shared with the backend contract.
  final String storageValue;

  /// Parses an unknown server value as an error rather than presenting stale readiness.
  static StationStatus fromStorageValue(String value) {
    return StationStatus.values.firstWhere(
      (StationStatus status) => status.storageValue == value,
      orElse: () => StationStatus.error,
    );
  }
}
