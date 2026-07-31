/// Stores a point-in-time, user-safe diagnostic report for field support and bug reports.
final class DiagnosticsSnapshot {
  /// Creates a complete snapshot whose values were read from active app adapters.
  const DiagnosticsSnapshot({
    required this.flavor,
    required this.apiBaseUrl,
    required this.connectivity,
    required this.firebase,
    required this.camera,
    required this.barcodeRecognition,
    required this.textRecognition,
    required this.notificationPermission,
    required this.scheduledReminderCount,
    required this.databasePath,
    required this.schemaVersion,
    required this.offlineQueueDepth,
    required this.lastFailure,
  });

  /// Identifies the compiled deployment flavor.
  final String flavor;

  /// Identifies the configured HTTP service base URL.
  final String apiBaseUrl;

  /// Summarizes the latest platform reachability observation.
  final String connectivity;

  /// Distinguishes Firebase configuration from runtime initialization success.
  final String firebase;

  /// Reports the real camera probe result when permission permits it.
  final String camera;

  /// Reports whether the local barcode bridge initialized successfully.
  final String barcodeRecognition;

  /// Reports whether the local Latin text bridge initialized successfully.
  final String textRecognition;

  /// Reports the actual Android or iOS notification authorization state.
  final String notificationPermission;

  /// Reports native scheduled notification count or its typed error.
  final String scheduledReminderCount;

  /// Reports the local Drift file path resolved from the active platform documents directory.
  final String databasePath;

  /// Reports the schema used by the active raw-SQL Drift database.
  final int schemaVersion;

  /// Reports durable offline HTTP operations waiting for replay.
  final String offlineQueueDepth;

  /// Reports the newest participating typed failure without leaking sensitive data.
  final String lastFailure;

  /// Produces a copyable text report that students can attach to a bug report.
  String toClipboardText() {
    return <String>[
      'Expiro diagnostics',
      'Flavor: $flavor',
      'API base URL: $apiBaseUrl',
      'Connectivity: $connectivity',
      'Firebase: $firebase',
      'Camera: $camera',
      'ML Kit barcode: $barcodeRecognition',
      'ML Kit text: $textRecognition',
      'Notification permission: $notificationPermission',
      'Scheduled reminders: $scheduledReminderCount',
      'Drift database: $databasePath',
      'Schema version: $schemaVersion',
      'Offline queue depth: $offlineQueueDepth',
      'Last failure: $lastFailure',
    ].join('\n');
  }
}
