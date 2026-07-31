import 'package:expiro/core/router/app_route.dart';

/// Navigates to date-validation details.
final class ValidationRoute extends AppRoute {
  /// Creates the validation route descriptor.
  const ValidationRoute();

  /// Canonical deep-link path for validation.
  static const String path = '/validation';

  /// Resolves this route's canonical location.
  @override
  String get location => path;
}
