/// Identifies the theme choice without making settings domain code depend on Flutter.
enum AppThemePreference {
  /// Defers color brightness to the operating-system preference.
  system('system'),

  /// Always uses the application light palette.
  light('light'),

  /// Always uses the application dark palette.
  dark('dark');

  /// Creates a persistence-safe theme preference.
  const AppThemePreference(this.storageValue);

  /// Stores a durable value rather than relying on enum position.
  final String storageValue;

  /// Parses persisted values safely, preserving the device preference by default.
  static AppThemePreference fromStorageValue(String value) {
    return AppThemePreference.values.firstWhere(
      (AppThemePreference preference) => preference.storageValue == value,
      orElse: () => AppThemePreference.system,
    );
  }
}
