import 'package:expiro/core/presentation/feature_status_screen.dart';
import 'package:expiro/core/presentation/navigation/app_navigation_section.dart';
import 'package:expiro/core/router/route_error_screen.dart';
import 'package:expiro/core/router/routes/accessibility_route.dart';
import 'package:expiro/core/router/routes/auth_route.dart';
import 'package:expiro/core/router/routes/feedback_route.dart';
import 'package:expiro/core/router/routes/inventory_route.dart';
import 'package:expiro/core/router/routes/iot_stations_route.dart';
import 'package:expiro/core/router/routes/recognition_route.dart';
import 'package:expiro/core/router/routes/reminders_route.dart';
import 'package:expiro/core/router/routes/scanner_route.dart';
import 'package:expiro/core/router/routes/settings_route.dart';
import 'package:expiro/core/router/routes/validation_route.dart';
import 'package:expiro/features/auth/presentation/auth_screen.dart';
import 'package:expiro/features/inventory/presentation/inventory_screen.dart';
import 'package:expiro/features/scanner/presentation/scanner_screen.dart';
import 'package:expiro/features/settings/presentation/settings_screen.dart';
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
            return const FeatureStatusScreen(
              title: 'Recognition',
              description:
                  'On-device and cloud recognition will select the best recovery path for this scan.',
              icon: Icons.document_scanner_outlined,
            );
          },
        ),
        GoRoute(
          path: ValidationRoute.path,
          builder: (BuildContext context, GoRouterState state) {
            return const FeatureStatusScreen(
              title: 'Date validation',
              description:
                  'Confidence-aware date checks will explain why a recovered expiry is accepted or needs confirmation.',
              icon: Icons.verified_outlined,
            );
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
            return const FeatureStatusScreen(
              title: 'Reminders',
              description:
                  'Expiry reminders will be scheduled locally so important products remain visible offline.',
              icon: Icons.notifications_active_outlined,
              section: AppNavigationSection.reminders,
            );
          },
        ),
        GoRoute(
          path: IotStationsRoute.path,
          builder: (BuildContext context, GoRouterState state) {
            return const FeatureStatusScreen(
              title: 'Scan stations',
              description:
                  'Paired ESP32-S3 stations will report live capture status and batch recovery results here.',
              icon: Icons.sensors_outlined,
            );
          },
        ),
        GoRoute(
          path: FeedbackRoute.path,
          builder: (BuildContext context, GoRouterState state) {
            return const FeatureStatusScreen(
              title: 'Feedback',
              description:
                  'Low-confidence corrections will be queued as anonymized training feedback after user review.',
              icon: Icons.rate_review_outlined,
            );
          },
        ),
        GoRoute(
          path: SettingsRoute.path,
          builder: (BuildContext context, GoRouterState state) {
            return const SettingsScreen();
          },
        ),
        GoRoute(
          path: AccessibilityRoute.path,
          builder: (BuildContext context, GoRouterState state) {
            return const FeatureStatusScreen(
              title: 'Accessibility',
              description:
                  'Text-to-speech, haptic feedback, and high-contrast options will be managed here.',
              icon: Icons.accessibility_new_outlined,
            );
          },
        ),
      ],
      errorBuilder: (BuildContext context, GoRouterState state) {
        return RouteErrorScreen(location: state.uri);
      },
    );
  }
}
