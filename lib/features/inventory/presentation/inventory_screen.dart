import 'package:expiro/core/presentation/navigation/app_navigation_scaffold.dart';
import 'package:expiro/core/presentation/navigation/app_navigation_section.dart';
import 'package:flutter/material.dart';

/// Shows shelf-life urgency at a glance for fast aisle decisions.
class InventoryScreen extends StatelessWidget {
  /// Creates the inventory entry screen.
  const InventoryScreen({super.key});

  /// Renders the urgency hierarchy that persisted inventory will use.
  @override
  Widget build(BuildContext context) {
    return AppNavigationScaffold(
      title: 'Inventory',
      section: AppNavigationSection.inventory,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          Text(
            'Shelf-life overview',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          const Text(
            'Products will be grouped by urgency when local inventory sync is enabled.',
          ),
          const SizedBox(height: 20),
          const _UrgencyCard(
            title: 'Vitamin C tablets',
            subtitle: 'Expired 2 days ago',
            urgency: _ShelfLifeUrgency.expired,
          ),
          const SizedBox(height: 12),
          const _UrgencyCard(
            title: 'Greek yogurt',
            subtitle: 'Expires in 4 days',
            urgency: _ShelfLifeUrgency.urgent,
          ),
          const SizedBox(height: 12),
          const _UrgencyCard(
            title: 'Pasta sauce',
            subtitle: 'Expires in 22 days',
            urgency: _ShelfLifeUrgency.soon,
          ),
          const SizedBox(height: 12),
          const _UrgencyCard(
            title: 'Rice',
            subtitle: 'Expires in 8 months',
            urgency: _ShelfLifeUrgency.fresh,
          ),
        ],
      ),
    );
  }
}

enum _ShelfLifeUrgency { expired, urgent, soon, fresh }

class _UrgencyCard extends StatelessWidget {
  const _UrgencyCard({
    required this.title,
    required this.subtitle,
    required this.urgency,
  });

  final String title;
  final String subtitle;
  final _ShelfLifeUrgency urgency;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final Color color = switch (urgency) {
      _ShelfLifeUrgency.expired => colorScheme.errorContainer,
      _ShelfLifeUrgency.urgent => Colors.orange.shade200,
      _ShelfLifeUrgency.soon => Colors.amber.shade200,
      _ShelfLifeUrgency.fresh => Colors.green.shade200,
    };

    return Card(
      color: color,
      child: ListTile(
        leading: const Icon(Icons.inventory_2_outlined),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
