import 'package:expiro/core/presentation/navigation/app_navigation_scaffold.dart';
import 'package:expiro/core/presentation/navigation/app_navigation_section.dart';
import 'package:flutter/material.dart';

/// Gives every feature a usable, consistent entry point while its workflow is added.
class FeatureStatusScreen extends StatelessWidget {
  /// Creates a feature entry point with clear scope and navigation behavior.
  const FeatureStatusScreen({
    super.key,
    required String title,
    required String description,
    required IconData icon,
    AppNavigationSection? section,
  }) : _title = title,
       _description = description,
       _icon = icon,
       _section = section;

  final String _title;
  final String _description;
  final IconData _icon;
  final AppNavigationSection? _section;

  /// Presents a readable feature overview suitable for development and demos.
  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return AppNavigationScaffold(
      title: _title,
      section: _section,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(_icon, color: colorScheme.primary, size: 48),
                    const SizedBox(height: 20),
                    Text(
                      _title,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    Text(_description),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
