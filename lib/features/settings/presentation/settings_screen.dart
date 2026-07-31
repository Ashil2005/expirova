import 'package:expiro/core/di/theme_mode_controller.dart';
import 'package:expiro/core/presentation/navigation/app_navigation_scaffold.dart';
import 'package:expiro/core/presentation/navigation/app_navigation_section.dart';
import 'package:expiro/core/router/routes/accessibility_route.dart';
import 'package:expiro/core/router/routes/feedback_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provides user-controlled appearance and future privacy configuration entry points.
class SettingsScreen extends ConsumerWidget {
  /// Creates the settings screen.
  const SettingsScreen({super.key});

  /// Renders theme selection through the shared Riverpod controller.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeMode activeMode = ref.watch(themeModeControllerProvider);

    return AppNavigationScaffold(
      title: 'Settings',
      section: AppNavigationSection.settings,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          Text('Appearance', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          RadioGroup<ThemeMode>(
            groupValue: activeMode,
            onChanged: (ThemeMode? mode) => _setThemeMode(ref, mode),
            child: const Column(
              children: <Widget>[
                RadioListTile<ThemeMode>(
                  title: Text('Use device setting'),
                  value: ThemeMode.system,
                ),
                RadioListTile<ThemeMode>(
                  title: Text('Light theme'),
                  value: ThemeMode.light,
                ),
                RadioListTile<ThemeMode>(
                  title: Text('Dark theme'),
                  value: ThemeMode.dark,
                ),
              ],
            ),
          ),
          const Divider(height: 40),
          ListTile(
            leading: const Icon(Icons.accessibility_new_outlined),
            title: const Text('Accessibility'),
            subtitle: const Text('Speech, haptics, and high-contrast options'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => const AccessibilityRoute().go(context),
          ),
          ListTile(
            leading: const Icon(Icons.rate_review_outlined),
            title: const Text('Feedback queue'),
            subtitle: const Text('Review low-confidence corrections'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => const FeedbackRoute().go(context),
          ),
        ],
      ),
    );
  }

  void _setThemeMode(WidgetRef ref, ThemeMode? mode) {
    if (mode != null) {
      ref.read(themeModeControllerProvider.notifier).setMode(mode);
    }
  }
}
