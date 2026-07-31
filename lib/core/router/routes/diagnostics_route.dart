import 'package:expiro/core/router/app_route.dart';

/// Navigates to the live device-support report.
final class DiagnosticsRoute extends AppRoute {
  /// Creates the diagnostics route descriptor.
  const DiagnosticsRoute();

  /// Canonical deep-link path for field diagnostics.
  static const String path = '/diagnostics';

  /// Resolves this route's canonical location.
  @override
  String get location => path;
}
