import 'package:expiro/core/router/app_route.dart';

/// Navigates to ESP32 scan-station management.
final class IotStationsRoute extends AppRoute {
  /// Creates the IoT station route descriptor.
  const IotStationsRoute();

  /// Canonical deep-link path for scan stations.
  static const String path = '/stations';

  /// Resolves this route's canonical location.
  @override
  String get location => path;
}
