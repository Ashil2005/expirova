/// Identifies the unit convention used in shelf-life and storage presentation.
enum MeasurementUnit {
  /// Uses metric measurements and Celsius labels.
  metric('metric'),

  /// Uses imperial measurements and Fahrenheit labels where shown.
  imperial('imperial');

  /// Creates a persistence-safe unit convention.
  const MeasurementUnit(this.storageValue);

  /// Stores a durable value rather than relying on enum position.
  final String storageValue;

  /// Parses a persisted unit safely, preserving metric as the regional default.
  static MeasurementUnit fromStorageValue(String value) {
    return MeasurementUnit.values.firstWhere(
      (MeasurementUnit unit) => unit.storageValue == value,
      orElse: () => MeasurementUnit.metric,
    );
  }
}
