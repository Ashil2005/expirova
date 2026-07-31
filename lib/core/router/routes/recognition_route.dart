import 'package:expiro/core/router/app_route.dart';

/// Navigates to recognition status and result orchestration.
final class RecognitionRoute extends AppRoute {
  /// Creates the recognition route descriptor.
  const RecognitionRoute();

  /// Canonical deep-link path for recognition.
  static const String path = '/recognition';

  /// Resolves this route's canonical location.
  @override
  String get location => path;
}
