import 'package:expiro/core/router/app_route.dart';

/// Navigates to the primary product scanning flow.
final class ScannerRoute extends AppRoute {
  /// Creates the scanner route descriptor.
  const ScannerRoute();

  /// Canonical deep-link path for scanner capture.
  static const String path = '/scan';

  /// Resolves this route's canonical location.
  @override
  String get location => path;
}
