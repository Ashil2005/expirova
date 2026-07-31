import 'package:expiro/features/inventory/domain/inventory_urgency.dart';
import 'package:flutter/material.dart';

/// Lets shoppers combine text search with a reachable urgency filter bar.
class InventoryFilterBar extends StatelessWidget {
  /// Creates a filter bar around the current search and shelf-life group selection.
  const InventoryFilterBar({
    super.key,
    required this.searchTerm,
    required this.selectedUrgency,
    required this.onSearchChanged,
    required this.onUrgencyChanged,
  });

  /// Supplies the visible search query.
  final String searchTerm;

  /// Supplies the currently selected urgency, or null for all products.
  final InventoryUrgency? selectedUrgency;

  /// Receives search updates as the user types.
  final ValueChanged<String> onSearchChanged;

  /// Receives optional shelf-life filter updates.
  final ValueChanged<InventoryUrgency?> onUrgencyChanged;

  /// Renders compact controls designed for a single-handed aisle workflow.
  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        TextField(
          onChanged: onSearchChanged,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search_outlined),
            hintText: 'Search product or barcode',
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: <Widget>[
              _FilterChip(
                label: 'All',
                selected: selectedUrgency == null,
                onSelected: () => onUrgencyChanged(null),
              ),
              _FilterChip(
                label: 'Expired',
                selected: selectedUrgency == InventoryUrgency.expired,
                onSelected: () => onUrgencyChanged(InventoryUrgency.expired),
              ),
              _FilterChip(
                label: '< 7 days',
                selected: selectedUrgency == InventoryUrgency.urgent,
                onSelected: () => onUrgencyChanged(InventoryUrgency.urgent),
              ),
              _FilterChip(
                label: '< 30 days',
                selected: selectedUrgency == InventoryUrgency.soon,
                onSelected: () => onUrgencyChanged(InventoryUrgency.soon),
              ),
              _FilterChip(
                label: 'Fresh',
                selected: selectedUrgency == InventoryUrgency.fresh,
                onSelected: () => onUrgencyChanged(InventoryUrgency.fresh),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (bool _) => onSelected(),
      ),
    );
  }
}
