import 'package:expiro/core/router/route_error_screen.dart';
import 'package:expiro/core/router/routes/accessibility_route.dart';
import 'package:expiro/core/router/routes/auth_route.dart';
import 'package:expiro/core/router/routes/diagnostics_route.dart';
import 'package:expiro/core/router/routes/feedback_route.dart';
import 'package:expiro/core/router/routes/inventory_route.dart';
import 'package:expiro/core/router/routes/iot_stations_route.dart';
import 'package:expiro/core/router/routes/recognition_route.dart';
import 'package:expiro/core/router/routes/reminders_route.dart';
import 'package:expiro/core/router/routes/scanner_route.dart';
import 'package:expiro/core/router/routes/settings_route.dart';
import 'package:expiro/core/router/routes/validation_route.dart';
import 'package:expiro/features/accessibility/presentation/accessibility_screen.dart';
import 'package:expiro/features/auth/presentation/auth_screen.dart';
import 'package:expiro/features/feedback/presentation/feedback_screen.dart';
import 'package:expiro/features/inventory/presentation/inventory_screen.dart';
import 'package:expiro/features/iot/presentation/iot_stations_screen.dart';
import 'package:expiro/features/recognition/presentation/recognition_screen.dart';
import 'package:expiro/features/reminders/presentation/reminders_screen.dart';
import 'package:expiro/features/scanner/presentation/scanner_screen.dart';
import 'package:expiro/features/settings/presentation/diagnostics_screen.dart';
import 'package:expiro/features/settings/presentation/settings_screen.dart';
import 'package:expiro/features/validation/presentation/validation_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Builds the complete route graph from typed route descriptors.
final class AppRouter {
  AppRouter._();

  /// Creates a router with safe deep-link handling and explicit feature entries.
  static GoRouter create() {
    return GoRouter(
      initialLocation: ScannerRoute.path,
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          redirect: (BuildContext context, GoRouterState state) {
            return ScannerRoute.path;
          },
        ),
        GoRoute(
          path: AuthRoute.path,
          builder: (BuildContext context, GoRouterState state) {
            return const AuthScreen();
          },
        ),
        GoRoute(
          path: ScannerRoute.path,
          builder: (BuildContext context, GoRouterState state) {
            return const ScannerScreen();
          },
        ),
        GoRoute(
          path: RecognitionRoute.path,
          builder: (BuildContext context, GoRouterState state) {
            return const RecognitionScreen();
          },
        ),
        GoRoute(
          path: ValidationRoute.path,
          builder: (BuildContext context, GoRouterState state) {
            return const ValidationScreen();
          },
        ),
        GoRoute(
          path: InventoryRoute.path,
          builder: (BuildContext context, GoRouterState state) {
            return const InventoryScreen();
          },
        ),
        GoRoute(
          path: RemindersRoute.path,
          builder: (BuildContext context, GoRouterState state) {
            return const RemindersScreen();
          },
        ),
        GoRoute(
          path: IotStationsRoute.path,
          builder: (BuildContext context, GoRouterState state) {
            return const IotStationsScreen();
          },
        ),
        GoRoute(
          path: FeedbackRoute.path,
          builder: (BuildContext context, GoRouterState state) {
            return const FeedbackScreen();
          },
        ),
        GoRoute(
          path: SettingsRoute.path,
          builder: (BuildContext context, GoRouterState state) {
            return const SettingsScreen();
          },
        ),
        GoRoute(
          path: DiagnosticsRoute.path,
          builder: (BuildContext context, GoRouterState state) {
            return const DiagnosticsScreen();
          },
        ),
        GoRoute(
          path: AccessibilityRoute.path,
          builder: (BuildContext context, GoRouterState state) {
            return const AccessibilityScreen();
          },
        ),
      ],
      errorBuilder: (BuildContext context, GoRouterState state) {
        return RouteErrorScreen(location: state.uri);
      },
    );
  }
}
