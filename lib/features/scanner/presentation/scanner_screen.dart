import 'package:expiro/core/presentation/navigation/app_navigation_scaffold.dart';
import 'package:expiro/core/presentation/navigation/app_navigation_section.dart';
import 'package:expiro/core/router/routes/inventory_route.dart';
import 'package:expiro/core/router/routes/recognition_route.dart';
import 'package:flutter/material.dart';

/// Introduces the capture workflow with clear, live-style recovery guidance.
class ScannerScreen extends StatelessWidget {
  /// Creates the scanner entry screen.
  const ScannerScreen({super.key});

  /// Renders scan guidance that remains useful before camera integration lands.
  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return AppNavigationScaffold(
      title: 'Expiro',
      section: AppNavigationSection.scanner,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          Text(
            'Recover expiry dates',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Scan a barcode, then capture several frames of the expiry label.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          Semantics(
            label:
                'Live scan guidance: hold steady, move closer, glare detected',
            liveRegion: true,
            child: Container(
              height: 260,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                color: colorScheme.surfaceContainerHighest,
              ),
              child: Stack(
                children: <Widget>[
                  Center(
                    child: Icon(
                      Icons.center_focus_strong_outlined,
                      color: colorScheme.primary,
                      size: 88,
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 16,
                    child: _GuidanceOverlay(colorScheme: colorScheme),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Capture confidence 74%',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          const LinearProgressIndicator(value: 0.74),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => const RecognitionRoute().go(context),
            icon: const Icon(Icons.camera_alt_outlined),
            label: const Text('Start guided capture'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => const InventoryRoute().go(context),
            icon: const Icon(Icons.inventory_2_outlined),
            label: const Text('View inventory'),
          ),
        ],
      ),
    );
  }
}

class _GuidanceOverlay extends StatelessWidget {
  const _GuidanceOverlay({required this.colorScheme});

  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: colorScheme.inverseSurface.withValues(alpha: 0.88),
      ),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            _GuidanceChip(
              label: 'Hold steady',
              icon: Icons.pan_tool_alt_outlined,
            ),
            _GuidanceChip(label: 'Move closer', icon: Icons.zoom_in),
            _GuidanceChip(
              label: 'Glare detected',
              icon: Icons.wb_sunny_outlined,
            ),
          ],
        ),
      ),
    );
  }
}

class _GuidanceChip extends StatelessWidget {
  const _GuidanceChip({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 16),
      label: Text(label),
      visualDensity: VisualDensity.compact,
    );
  }
}
