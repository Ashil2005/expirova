/// Captures whether Firebase was requested and actually initialized for this app process.
final class FirebaseRuntimeState {
  /// Creates immutable startup state so diagnostics can distinguish configuration from success.
  const FirebaseRuntimeState({
    required this.enabledByConfiguration,
    required this.initialized,
  });

  /// Indicates whether the current flavor explicitly enabled Firebase adapters.
  final bool enabledByConfiguration;

  /// Indicates whether Firebase initialization completed before the app was shown.
  final bool initialized;
}
