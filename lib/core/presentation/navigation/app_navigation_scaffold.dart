import 'package:expiro/core/presentation/navigation/app_navigation_section.dart';
import 'package:expiro/core/router/routes/inventory_route.dart';
import 'package:expiro/core/router/routes/reminders_route.dart';
import 'package:expiro/core/router/routes/scanner_route.dart';
import 'package:expiro/core/router/routes/settings_route.dart';
import 'package:flutter/material.dart';

/// Provides persistent, thumb-reachable navigation for the primary aisle workflows.
class AppNavigationScaffold extends StatelessWidget {
  /// Creates a screen frame with optional persistent application navigation.
  const AppNavigationScaffold({
    super.key,
    required String title,
    required Widget child,
    AppNavigationSection? section,
  }) : _title = title,
       _child = child,
       _section = section;

  final String _title;
  final Widget _child;
  final AppNavigationSection? _section;

  /// Renders a safe, accessible page chrome around the supplied feature content.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_title)),
      body: SafeArea(child: _child),
      bottomNavigationBar: _section == null
          ? null
          : NavigationBar(
              selectedIndex: _section.index,
              onDestinationSelected: (int index) => _navigate(context, index),
              destinations: const <NavigationDestination>[
                NavigationDestination(
                  icon: Icon(Icons.qr_code_scanner_outlined),
                  selectedIcon: Icon(Icons.qr_code_scanner),
                  label: 'Scan',
                ),
                NavigationDestination(
                  icon: Icon(Icons.inventory_2_outlined),
                  selectedIcon: Icon(Icons.inventory_2),
                  label: 'Inventory',
                ),
                NavigationDestination(
                  icon: Icon(Icons.notifications_none),
                  selectedIcon: Icon(Icons.notifications),
                  label: 'Reminders',
                ),
                NavigationDestination(
                  icon: Icon(Icons.tune_outlined),
                  selectedIcon: Icon(Icons.tune),
                  label: 'Settings',
                ),
              ],
            ),
    );
  }

  void _navigate(BuildContext context, int index) {
    switch (AppNavigationSection.values[index]) {
      case AppNavigationSection.scanner:
        const ScannerRoute().go(context);
      case AppNavigationSection.inventory:
        const InventoryRoute().go(context);
      case AppNavigationSection.reminders:
        const RemindersRoute().go(context);
      case AppNavigationSection.settings:
        const SettingsRoute().go(context);
    }
  }
}
