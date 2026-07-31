import 'package:expiro/core/router/app_route.dart';

/// Navigates to authentication and anonymous-access choices.
final class AuthRoute extends AppRoute {
  /// Creates the authentication route descriptor.
  const AuthRoute();

  /// Canonical deep-link path for authentication.
  static const String path = '/auth';

  /// Resolves this route's canonical location.
  @override
  String get location => path;
}
