/// Identifies a persistent bottom-navigation destination for thumb-friendly access.
enum AppNavigationSection {
  /// Primary barcode and expiry capture flow.
  scanner,

  /// Saved products ordered by shelf-life urgency.
  inventory,

  /// Scheduled expiry alerts and snoozes.
  reminders,

  /// Configuration and user-controlled privacy settings.
  settings,
}
