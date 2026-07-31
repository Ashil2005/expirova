import 'package:dynamic_color/dynamic_color.dart';
import 'package:expiro/core/di/app_environment_provider.dart';
import 'package:expiro/core/di/app_router_provider.dart';
import 'package:expiro/core/di/theme_mode_controller.dart';
import 'package:expiro/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Root widget that composes routing, dynamic color, and scoped dependencies.
class ExpiroApp extends ConsumerWidget {
  /// Creates the root application widget.
  const ExpiroApp({super.key});

  /// Rebuilds MaterialApp when user settings or platform color changes.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final GoRouter router = ref.watch(appRouterProvider);
    final ThemeMode themeMode = ref.watch(themeModeControllerProvider);
    final String flavor = ref.watch(appEnvironmentProvider).flavor.value;

    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        return MaterialApp.router(
          title: 'Expiro ($flavor)',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(lightDynamic),
          darkTheme: AppTheme.dark(darkDynamic),
          themeMode: themeMode,
          routerConfig: router,
        );
      },
    );
  }
}
