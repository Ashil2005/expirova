import 'package:expiro/core/router/app_route.dart';

/// Navigates to locally stored product inventory.
final class InventoryRoute extends AppRoute {
  /// Creates the inventory route descriptor.
  const InventoryRoute();

  /// Canonical deep-link path for inventory.
  static const String path = '/inventory';

  /// Resolves this route's canonical location.
  @override
  String get location => path;
}
