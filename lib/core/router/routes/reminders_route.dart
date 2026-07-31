import 'package:expiro/core/router/app_route.dart';

/// Navigates to expiry reminder management.
final class RemindersRoute extends AppRoute {
  /// Creates the reminders route descriptor.
  const RemindersRoute();

  /// Canonical deep-link path for reminders.
  static const String path = '/reminders';

  /// Resolves this route's canonical location.
  @override
  String get location => path;
}
