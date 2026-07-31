/// Identifies how an inventory record entered the local source of truth.
enum InventorySource {
  /// The item was recovered through the handheld mobile scanning flow.
  mobileScan('mobile_scan'),

  /// The item was received from a paired fixed ESP32 scan station.
  stationScan('station_scan'),

  /// The user created or corrected the item without a successful scan.
  manualEntry('manual_entry'),

  /// The item was imported from an approved user export.
  import('import');

  /// Creates a source with a stable persistence value instead of enum ordering.
  const InventorySource(this.storageValue);

  /// Stores the backward-compatible database and API value for this source.
  final String storageValue;

  /// Converts persisted values safely, preserving manual ownership for unknown sources.
  static InventorySource fromStorageValue(String value) {
    return InventorySource.values.firstWhere(
      (InventorySource source) => source.storageValue == value,
      orElse: () => InventorySource.manualEntry,
    );
  }
}
