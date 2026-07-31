/// Supported deployment targets for configuration selected at build time.
enum AppFlavor {
  /// Local developer configuration with local-service defaults.
  dev('dev'),

  /// Shared pre-production configuration for team validation.
  staging('staging'),

  /// Production configuration with operational safeguards enabled.
  prod('prod');

  /// Creates a flavor with the value accepted by the FLAVOR Dart define.
  const AppFlavor(this.value);

  /// Machine-readable value used by the build configuration.
  final String value;

  /// Converts a supplied build value into a safe flavor defaulting to dev.
  static AppFlavor fromValue(String value) {
    return switch (value.toLowerCase()) {
      'staging' => AppFlavor.staging,
      'prod' => AppFlavor.prod,
      _ => AppFlavor.dev,
    };
  }
}

/// Immutable configuration loaded only from compile-time Dart defines.
final class AppEnvironment {
  /// Creates an environment so tests and alternate launchers can override it.
  const AppEnvironment({
    required this.flavor,
    required this.apiBaseUrl,
    required this.enableNetworkLogging,
    required this.enableFirebase,
  });

  /// Selects endpoints and safe defaults for the current deployment.
  final AppFlavor flavor;

  /// Identifies the backend endpoint without embedding a secret in the app.
  final Uri apiBaseUrl;

  /// Enables diagnostic request logging only for non-production builds.
  final bool enableNetworkLogging;

  /// Enables configured Firebase adapters instead of local development fakes.
  final bool enableFirebase;

  /// Whether the application should avoid production-only diagnostic behavior.
  bool get isProduction => flavor == AppFlavor.prod;

  /// Reads compile-time defines while preserving safe local defaults.
  factory AppEnvironment.fromDartDefines() {
    const String flavorValue = String.fromEnvironment(
      'FLAVOR',
      defaultValue: 'dev',
    );
    const String configuredBaseUrl = String.fromEnvironment('API_BASE_URL');
    const bool configuredLogging = bool.fromEnvironment(
      'ENABLE_NETWORK_LOGGING',
      defaultValue: true,
    );
    const bool configuredFirebase = bool.fromEnvironment(
      'ENABLE_FIREBASE',
      defaultValue: false,
    );
    final AppFlavor flavor = AppFlavor.fromValue(flavorValue);

    return AppEnvironment(
      flavor: flavor,
      apiBaseUrl: _configuredOrDefaultBaseUrl(configuredBaseUrl, flavor),
      enableNetworkLogging: flavor == AppFlavor.prod
          ? false
          : configuredLogging,
      enableFirebase: configuredFirebase,
    );
  }

  static Uri _configuredOrDefaultBaseUrl(
    String configuredValue,
    AppFlavor flavor,
  ) {
    final Uri? configuredUri = Uri.tryParse(configuredValue);
    if (configuredUri != null &&
        configuredUri.hasScheme &&
        configuredUri.host.isNotEmpty) {
      return configuredUri;
    }

    return switch (flavor) {
      AppFlavor.dev => Uri.parse('http://10.0.2.2:8000'),
      AppFlavor.staging => Uri.parse('https://staging-api.expiro.example'),
      AppFlavor.prod => Uri.parse('https://api.expiro.example'),
    };
  }
}
