import 'package:expiro/core/router/app_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Owns the router lifecycle inside Riverpod so tests can override it safely.
final Provider<GoRouter> appRouterProvider = Provider<GoRouter>((Ref ref) {
  final GoRouter router = AppRouter.create();
  ref.onDispose(router.dispose);
  return router;
});
