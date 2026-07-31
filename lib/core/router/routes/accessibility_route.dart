import 'package:expiro/core/router/app_route.dart';

/// Navigates to accessibility preferences and assistive controls.
final class AccessibilityRoute extends AppRoute {
  /// Creates the accessibility route descriptor.
  const AccessibilityRoute();

  /// Canonical deep-link path for accessibility.
  static const String path = '/accessibility';

  /// Resolves this route's canonical location.
  @override
  String get location => path;
}
