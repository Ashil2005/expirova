import 'package:expiro/core/diagnostics/diagnostics_snapshot.dart';
import 'package:expiro/core/presentation/navigation/app_navigation_scaffold.dart';
import 'package:expiro/core/presentation/navigation/app_navigation_section.dart';
import 'package:expiro/features/settings/presentation/diagnostics_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shows copyable, live field diagnostics for a device that cannot attach a debugger.
class DiagnosticsScreen extends ConsumerWidget {
  /// Creates the diagnostic screen reached from Settings or the /diagnostics deep link.
  const DiagnosticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<DiagnosticsSnapshot> snapshot = ref.watch(
      diagnosticsSnapshotProvider,
    );
    return AppNavigationScaffold(
      title: 'Diagnostics',
      section: AppNavigationSection.settings,
      child: snapshot.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stackTrace) => _DiagnosticsFailure(
          onRetry: () => ref.invalidate(diagnosticsSnapshotProvider),
        ),
        data: (DiagnosticsSnapshot value) => _DiagnosticsReport(
          snapshot: value,
          onCopy: () => _copy(context, value),
          onRefresh: () => ref.invalidate(diagnosticsSnapshotProvider),
        ),
      ),
    );
  }

  Future<void> _copy(BuildContext context, DiagnosticsSnapshot snapshot) async {
    await Clipboard.setData(ClipboardData(text: snapshot.toClipboardText()));
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Diagnostics copied.')));
  }
}

class _DiagnosticsFailure extends StatelessWidget {
  const _DiagnosticsFailure({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: FilledButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh_outlined),
        label: const Text('Retry diagnostics'),
      ),
    );
  }
}

class _DiagnosticsReport extends StatelessWidget {
  const _DiagnosticsReport({
    required this.snapshot,
    required this.onCopy,
    required this.onRefresh,
  });

  final DiagnosticsSnapshot snapshot;
  final VoidCallback onCopy;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final List<(String, String)> rows = <(String, String)>[
      ('Flavor', snapshot.flavor),
      ('API base URL', snapshot.apiBaseUrl),
      ('Connectivity', snapshot.connectivity),
      ('Firebase', snapshot.firebase),
      ('Camera', snapshot.camera),
      ('ML Kit barcode', snapshot.barcodeRecognition),
      ('ML Kit text', snapshot.textRecognition),
      ('Notification permission', snapshot.notificationPermission),
      ('Scheduled reminders', snapshot.scheduledReminderCount),
      ('Drift database', snapshot.databasePath),
      ('Schema version', snapshot.schemaVersion.toString()),
      ('Offline queue depth', snapshot.offlineQueueDepth),
      ('Last recorded failure', snapshot.lastFailure),
    ];
    return ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        Text(
          'Live device report',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        const Text(
          'Values are read from the running app and native plugin bridges.',
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: <Widget>[
            FilledButton.icon(
              onPressed: onCopy,
              icon: const Icon(Icons.copy_outlined),
              label: const Text('Copy diagnostics'),
            ),
            OutlinedButton.icon(
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_outlined),
              label: const Text('Refresh'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        for (final (String label, String value) in rows)
          _DiagnosticRow(label: label, value: value),
      ],
    );
  }
}

class _DiagnosticRow extends StatelessWidget {
  const _DiagnosticRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(title: Text(label), subtitle: SelectableText(value)),
    );
  }
}
