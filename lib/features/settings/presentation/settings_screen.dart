import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/presentation/navigation/app_navigation_scaffold.dart';
import 'package:expiro/core/presentation/navigation/app_navigation_section.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/core/router/routes/accessibility_route.dart';
import 'package:expiro/core/router/routes/diagnostics_route.dart';
import 'package:expiro/core/router/routes/feedback_route.dart';
import 'package:expiro/features/recognition/domain/recognition_mode.dart';
import 'package:expiro/features/settings/data/services/inventory_export_service.dart';
import 'package:expiro/features/settings/domain/app_theme_preference.dart';
import 'package:expiro/features/settings/domain/measurement_unit.dart';
import 'package:expiro/features/settings/domain/user_settings.dart';
import 'package:expiro/features/settings/presentation/settings_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provides durable privacy, quality, theme, and data controls for the application.
class SettingsScreen extends ConsumerWidget {
  /// Creates the application settings screen.
  const SettingsScreen({super.key});

  /// Renders persistent controls with enough context for users to make informed choices.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final UserSettings settings = ref.watch(userSettingsControllerProvider);
    return AppNavigationScaffold(
      title: 'Settings',
      section: AppNavigationSection.settings,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          Text('Appearance', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          SegmentedButton<AppThemePreference>(
            segments: const <ButtonSegment<AppThemePreference>>[
              ButtonSegment<AppThemePreference>(
                value: AppThemePreference.system,
                label: Text('System'),
              ),
              ButtonSegment<AppThemePreference>(
                value: AppThemePreference.light,
                label: Text('Light'),
              ),
              ButtonSegment<AppThemePreference>(
                value: AppThemePreference.dark,
                label: Text('Dark'),
              ),
            ],
            selected: <AppThemePreference>{settings.themePreference},
            onSelectionChanged: (Set<AppThemePreference> selected) {
              _save(
                context,
                ref,
                settings.copyWith(themePreference: selected.first),
              );
            },
          ),
          const Divider(height: 40),
          Text('Recognition', style: Theme.of(context).textTheme.titleLarge),
          SwitchListTile.adaptive(
            value: settings.offlineMode,
            onChanged: (bool enabled) => _save(
              context,
              ref,
              settings.copyWith(
                offlineMode: enabled,
                recognitionPreferences: settings.recognitionPreferences
                    .copyWith(
                      allowCloudProcessing: enabled
                          ? false
                          : settings
                                .recognitionPreferences
                                .allowCloudProcessing,
                    ),
              ),
            ),
            title: const Text('Offline-only recognition'),
            subtitle: const Text('Keeps image-derived evidence on this device'),
          ),
          SwitchListTile.adaptive(
            value:
                settings.recognitionPreferences.allowCloudProcessing &&
                !settings.offlineMode,
            onChanged: settings.offlineMode
                ? null
                : (bool enabled) => _save(
                    context,
                    ref,
                    settings.copyWith(
                      recognitionPreferences: settings.recognitionPreferences
                          .copyWith(allowCloudProcessing: enabled),
                    ),
                  ),
            title: const Text('Allow cloud enhancement'),
            subtitle: const Text(
              'Escalates difficult labels only when local confidence is low',
            ),
          ),
          _ThresholdSlider(
            label: 'Cloud escalation threshold',
            value: settings.recognitionPreferences.cloudEscalationThreshold,
            onChanged: (double value) => _save(
              context,
              ref,
              settings.copyWith(
                recognitionPreferences: settings.recognitionPreferences
                    .copyWith(cloudEscalationThreshold: value),
              ),
            ),
          ),
          _ThresholdSlider(
            label: 'Ask-for-confirmation threshold',
            value: settings.recognitionPreferences.confirmationThreshold,
            onChanged: (double value) => _save(
              context,
              ref,
              settings.copyWith(
                recognitionPreferences: settings.recognitionPreferences
                    .copyWith(confirmationThreshold: value),
              ),
            ),
          ),
          DropdownButtonFormField<RecognitionMode>(
            initialValue: settings.recognitionPreferences.mode,
            decoration: const InputDecoration(
              labelText: 'Recognition preference',
            ),
            items: RecognitionMode.values
                .map(
                  (RecognitionMode mode) => DropdownMenuItem<RecognitionMode>(
                    value: mode,
                    child: Text(_modeLabel(mode)),
                  ),
                )
                .toList(growable: false),
            onChanged: (RecognitionMode? mode) {
              if (mode == null) {
                return;
              }
              _save(
                context,
                ref,
                settings.copyWith(
                  recognitionPreferences: settings.recognitionPreferences
                      .copyWith(mode: mode),
                ),
              );
            },
          ),
          const Divider(height: 40),
          Text(
            'Reminders and units',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          SwitchListTile.adaptive(
            value: settings.notificationsEnabled,
            onChanged: (bool enabled) => _save(
              context,
              ref,
              settings.copyWith(notificationsEnabled: enabled),
            ),
            title: const Text('Expiry reminders'),
            subtitle: const Text(
              'Schedule local alerts and resync them after app restart',
            ),
          ),
          DropdownButtonFormField<MeasurementUnit>(
            initialValue: settings.measurementUnit,
            decoration: const InputDecoration(labelText: 'Units'),
            items: MeasurementUnit.values
                .map(
                  (MeasurementUnit unit) => DropdownMenuItem<MeasurementUnit>(
                    value: unit,
                    child: Text(
                      unit == MeasurementUnit.metric ? 'Metric' : 'Imperial',
                    ),
                  ),
                )
                .toList(growable: false),
            onChanged: (MeasurementUnit? unit) {
              if (unit != null) {
                _save(context, ref, settings.copyWith(measurementUnit: unit));
              }
            },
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
          ListTile(
            leading: const Icon(Icons.health_and_safety_outlined),
            title: const Text('Device diagnostics'),
            subtitle: const Text(
              'Copy live camera, database, and service status',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => const DiagnosticsRoute().go(context),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => _exportInventory(context, ref),
            icon: const Icon(Icons.file_download_outlined),
            label: const Text('Copy inventory export'),
          ),
        ],
      ),
    );
  }

  Future<void> _save(
    BuildContext context,
    WidgetRef ref,
    UserSettings next,
  ) async {
    final Result<void, StorageFailure> outcome = await ref
        .read(userSettingsControllerProvider.notifier)
        .update(next);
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

  Future<void> _exportInventory(BuildContext context, WidgetRef ref) async {
    final InventoryExportService service = await ref.read(
      inventoryExportServiceProvider.future,
    );
    final Result<String, StorageFailure> outcome = await service
        .exportInventoryJson();
    if (!context.mounted) {
      return;
    }
    final String message = outcome.fold(
      onSuccess: (String export) {
        Clipboard.setData(ClipboardData(text: export));
        return 'Inventory JSON copied to the clipboard.';
      },
      onFailure: (StorageFailure failure) => failure.message,
    );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String _modeLabel(RecognitionMode mode) {
    return switch (mode) {
      RecognitionMode.onDeviceOnly => 'On-device only',
      RecognitionMode.balanced => 'Balanced',
      RecognitionMode.cloudPreferred => 'Cloud preferred',
    };
  }
}

class _ThresholdSlider extends StatelessWidget {
  const _ThresholdSlider({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('$label: ${(value * 100).round()}%'),
        Slider(value: value, min: 0.5, max: 0.99, onChanged: onChanged),
      ],
    );
  }
}
