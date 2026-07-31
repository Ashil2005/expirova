import 'package:expiro/core/router/app_route.dart';

/// Navigates to user preferences and data controls.
final class SettingsRoute extends AppRoute {
  /// Creates the settings route descriptor.
  const SettingsRoute();

  /// Canonical deep-link path for settings.
  static const String path = '/settings';

  /// Resolves this route's canonical location.
  @override
  String get location => path;
}
