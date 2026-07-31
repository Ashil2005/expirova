import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Base contract for routes whose locations are represented by Dart types.
abstract base class AppRoute {
  /// Creates a typed route descriptor.
  const AppRoute();

  /// Resolves the route to a concrete, deep-linkable location.
  String get location;

  /// Replaces the active route with this descriptor's location.
  void go(BuildContext context) {
    context.go(location);
  }

  /// Pushes this descriptor's location and returns any typed result.
  Future<T?> push<T extends Object?>(BuildContext context) {
    return context.push<T>(location);
  }
}
