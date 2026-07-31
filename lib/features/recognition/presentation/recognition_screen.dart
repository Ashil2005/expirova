import 'package:expiro/core/presentation/navigation/app_navigation_scaffold.dart';
import 'package:expiro/core/router/routes/scanner_route.dart';
import 'package:expiro/features/recognition/domain/recognition_preferences.dart';
import 'package:expiro/features/recognition/presentation/recognition_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Explains the active dual-path recognition policy and links users into the camera workflow.
class RecognitionScreen extends ConsumerWidget {
  /// Creates the recognition overview screen.
  const RecognitionScreen({super.key});

  /// Renders the active privacy and confidence strategy without exposing implementation details.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final RecognitionPreferences preferences = ref.watch(
      recognitionPreferencesProvider,
    );
    return AppNavigationScaffold(
      title: 'Recognition',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          Text(
            'Dual-path recognition',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          const Text(
            'Expiro starts on-device, then escalates only when evidence and consent justify backend enhancement.',
          ),
          const SizedBox(height: 20),
          _PathCard(
            icon: Icons.phone_android_outlined,
            title: 'On-device fast path',
            description:
                'Barcode context, ML Kit text recognition, multi-frame fusion, and pure-Dart validation.',
          ),
          const SizedBox(height: 12),
          _PathCard(
            icon: Icons.cloud_outlined,
            title: 'Cloud recovery path',
            description: preferences.allowCloudProcessing
                ? 'Enabled below ${(preferences.cloudEscalationThreshold * 100).round()}% local confidence.'
                : 'Disabled by your privacy or offline setting.',
          ),
          const SizedBox(height: 20),
          Text('Current mode: ${preferences.mode.name}'),
          Text(
            'User confirmation below ${(preferences.confirmationThreshold * 100).round()}% confidence.',
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => const ScannerRoute().go(context),
            icon: const Icon(Icons.document_scanner_outlined),
            label: const Text('Start a scan'),
          ),
        ],
      ),
    );
  }
}

class _PathCard extends StatelessWidget {
  const _PathCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(description),
      ),
    );
  }
}
