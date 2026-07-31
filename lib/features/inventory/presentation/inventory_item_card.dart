import 'package:expiro/features/inventory/domain/inventory_item.dart';
import 'package:expiro/features/inventory/domain/inventory_urgency.dart';
import 'package:flutter/material.dart';

/// Presents one inventory product with color-coded urgency and confidence review status.
class InventoryItemCard extends StatelessWidget {
  /// Creates a visual inventory card for one locally authoritative product record.
  const InventoryItemCard({super.key, required this.item, required this.now});

  /// Supplies the product record to display.
  final InventoryItem item;

  /// Supplies a caller-owned clock so urgency remains consistent within one list build.
  final DateTime now;

  /// Renders product details that support a fast disposal or restocking decision.
  @override
  Widget build(BuildContext context) {
    final InventoryUrgency urgency = item.urgencyAt(now);
    final Color color = _backgroundColor(context, urgency);
    return Card(
      color: color,
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Icon(_iconFor(urgency)),
        title: Text(item.productName),
        subtitle: Text(
          '${_expiryLabel(item.expiryAt)} - ${(item.confidence * 100).round()}% confidence',
        ),
        trailing: item.requiresConfirmation
            ? const Icon(
                Icons.warning_amber_outlined,
                semanticLabel: 'Needs confirmation',
              )
            : null,
      ),
    );
  }

  Color _backgroundColor(BuildContext context, InventoryUrgency urgency) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return switch (urgency) {
      InventoryUrgency.expired => colors.errorContainer,
      InventoryUrgency.urgent => colors.tertiaryContainer,
      InventoryUrgency.soon => colors.secondaryContainer,
      InventoryUrgency.fresh => colors.primaryContainer,
    };
  }

  IconData _iconFor(InventoryUrgency urgency) {
    return switch (urgency) {
      InventoryUrgency.expired => Icons.error_outline,
      InventoryUrgency.urgent => Icons.warning_amber_outlined,
      InventoryUrgency.soon => Icons.schedule_outlined,
      InventoryUrgency.fresh => Icons.verified_outlined,
    };
  }

  String _expiryLabel(DateTime date) {
    final DateTime local = date.toLocal();
    return 'Expires ${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year}';
  }
}
