import 'package:expiro/core/router/app_route.dart';

/// Navigates to confidence-correction feedback.
final class FeedbackRoute extends AppRoute {
  /// Creates the feedback route descriptor.
  const FeedbackRoute();

  /// Canonical deep-link path for feedback.
  static const String path = '/feedback';

  /// Resolves this route's canonical location.
  @override
  String get location => path;
}
