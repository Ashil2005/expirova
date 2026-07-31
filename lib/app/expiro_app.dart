import 'package:dynamic_color/dynamic_color.dart';
import 'package:expiro/core/di/app_environment_provider.dart';
import 'package:expiro/core/di/app_router_provider.dart';
import 'package:expiro/core/theme/app_theme.dart';
import 'package:expiro/features/reminders/presentation/reminder_providers.dart';
import 'package:expiro/features/settings/domain/app_theme_preference.dart';
import 'package:expiro/features/settings/domain/user_settings.dart';
import 'package:expiro/features/settings/presentation/settings_providers.dart';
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
    final UserSettings settings = ref.watch(userSettingsControllerProvider);
    final String flavor = ref.watch(appEnvironmentProvider).flavor.value;
    ref.watch(reminderBootstrapProvider);

    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        return MaterialApp.router(
          title: 'Expiro ($flavor)',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(
            lightDynamic,
            highContrast: settings.highContrast,
          ),
          darkTheme: AppTheme.dark(
            darkDynamic,
            highContrast: settings.highContrast,
          ),
          themeMode: _themeMode(settings.themePreference),
          routerConfig: router,
        );
      },
    );
  }

  ThemeMode _themeMode(AppThemePreference preference) {
    return switch (preference) {
      AppThemePreference.system => ThemeMode.system,
      AppThemePreference.light => ThemeMode.light,
      AppThemePreference.dark => ThemeMode.dark,
    };
  }
}
