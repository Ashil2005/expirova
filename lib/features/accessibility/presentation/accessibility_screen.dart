import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/presentation/navigation/app_navigation_scaffold.dart';
import 'package:expiro/core/presentation/navigation/app_navigation_section.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/accessibility/domain/accessibility_announcement.dart';
import 'package:expiro/features/accessibility/domain/accessibility_service.dart';
import 'package:expiro/features/accessibility/presentation/accessibility_providers.dart';
import 'package:expiro/features/settings/domain/user_settings.dart';
import 'package:expiro/features/settings/presentation/settings_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Lets users choose spoken, tactile, and high-contrast support for aisle scanning.
class AccessibilityScreen extends ConsumerWidget {
  /// Creates the assistive preferences screen.
  const AccessibilityScreen({super.key});

  /// Renders controls backed by persistent user settings and a test announcement action.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final UserSettings settings = ref.watch(userSettingsControllerProvider);
    return AppNavigationScaffold(
      title: 'Accessibility',
      section: AppNavigationSection.settings,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          Text(
            'Assistive scanning',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          const Text(
            'Use spoken results and tactile confirmation when handling products one-handed.',
          ),
          const SizedBox(height: 16),
          SwitchListTile.adaptive(
            value: settings.textToSpeechEnabled,
            onChanged: (bool enabled) => _save(
              context,
              ref,
              settings.copyWith(textToSpeechEnabled: enabled),
            ),
            title: const Text('Speak recognized dates'),
            subtitle: const Text('Reads confidence-aware scan outcomes aloud'),
          ),
          SwitchListTile.adaptive(
            value: settings.hapticFeedbackEnabled,
            onChanged: (bool enabled) => _save(
              context,
              ref,
              settings.copyWith(hapticFeedbackEnabled: enabled),
            ),
            title: const Text('Success haptic'),
            subtitle: const Text('Provides a tactile cue after a useful scan'),
          ),
          SwitchListTile.adaptive(
            value: settings.highContrast,
            onChanged: (bool enabled) =>
                _save(context, ref, settings.copyWith(highContrast: enabled)),
            title: const Text('High contrast'),
            subtitle: const Text('Strengthens visual contrast across the app'),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => _testAnnouncement(context, ref, settings),
            icon: const Icon(Icons.volume_up_outlined),
            label: const Text('Test scan readout'),
          ),
        ],
      ),
    );
  }

  Future<void> _save(
    BuildContext context,
    WidgetRef ref,
    UserSettings settings,
  ) async {
    final Result<void, StorageFailure> outcome = await ref
        .read(userSettingsControllerProvider.notifier)
        .update(settings);
    if (!context.mounted) {
      return;
    }
    final String? error = outcome.fold(
      onSuccess: (void _) => null,
      onFailure: (StorageFailure failure) => failure.message,
    );
    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _testAnnouncement(
    BuildContext context,
    WidgetRef ref,
    UserSettings settings,
  ) async {
    final AccessibilityService service = ref.read(accessibilityServiceProvider);
    final Result<void, UnexpectedFailure> outcome = await service.announce(
      announcement: const AccessibilityAnnouncement(
        message: 'Expiry recovered: 31 August 2027. Confidence 92 percent.',
        isSuccess: true,
      ),
      textToSpeechEnabled: settings.textToSpeechEnabled,
      hapticFeedbackEnabled: settings.hapticFeedbackEnabled,
    );
    if (!context.mounted) {
      return;
    }
    final String message = outcome.fold(
      onSuccess: (void _) => 'Assistive readout sent.',
      onFailure: (UnexpectedFailure failure) => failure.message,
    );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}
