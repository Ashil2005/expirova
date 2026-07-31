import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/presentation/navigation/app_navigation_scaffold.dart';
import 'package:expiro/core/presentation/navigation/app_navigation_section.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/features/inventory/domain/inventory_item.dart';
import 'package:expiro/features/inventory/domain/inventory_query.dart';
import 'package:expiro/features/inventory/domain/inventory_urgency.dart';
import 'package:expiro/features/inventory/presentation/inventory_filter_bar.dart';
import 'package:expiro/features/inventory/presentation/inventory_item_card.dart';
import 'package:expiro/features/inventory/presentation/inventory_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shows searchable inventory grouped by remaining shelf-life urgency.
class InventoryScreen extends ConsumerStatefulWidget {
  /// Creates the offline-first inventory overview screen.
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  String _searchTerm = '';
  InventoryUrgency? _urgency;

  @override
  Widget build(BuildContext context) {
    final AsyncValue<Result<List<InventoryItem>, StorageFailure>> items = ref
        .watch(inventoryItemsProvider);
    final DateTime now = DateTime.now();
    return AppNavigationScaffold(
      title: 'Inventory',
      section: AppNavigationSection.inventory,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: <Widget>[
            InventoryFilterBar(
              searchTerm: _searchTerm,
              selectedUrgency: _urgency,
              onSearchChanged: (String value) {
                setState(() {
                  _searchTerm = value;
                });
              },
              onUrgencyChanged: (InventoryUrgency? value) {
                setState(() {
                  _urgency = value;
                });
              },
            ),
            const SizedBox(height: 16),
            Expanded(
              child: items.when(
                data: (Result<List<InventoryItem>, StorageFailure> result) {
                  return result.fold(
                    onSuccess: (List<InventoryItem> values) {
                      final List<InventoryItem> filtered = InventoryQuery(
                        searchTerm: _searchTerm,
                        urgency: _urgency,
                      ).apply(values, now);
                      return _InventoryList(items: filtered, now: now);
                    },
                    onFailure: (StorageFailure failure) =>
                        _InventoryFailure(message: failure.message),
                  );
                },
                error: (Object error, StackTrace stackTrace) =>
                    const _InventoryFailure(
                      message: 'Inventory is temporarily unavailable.',
                    ),
                loading: () => const Center(child: CircularProgressIndicator()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InventoryList extends StatelessWidget {
  const _InventoryList({required this.items, required this.now});

  final List<InventoryItem> items;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Center(
        child: Text('No matching products. Scan a package to add its expiry.'),
      );
    }
    return ListView(
      children: InventoryUrgency.values
          .expand((InventoryUrgency urgency) {
            final List<InventoryItem> group = items
                .where((InventoryItem item) => item.urgencyAt(now) == urgency)
                .toList(growable: false);
            if (group.isEmpty) {
              return const <Widget>[];
            }
            return <Widget>[
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 8),
                child: Text(
                  _heading(urgency),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              ...group.map(
                (InventoryItem item) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: InventoryItemCard(item: item, now: now),
                ),
              ),
            ];
          })
          .toList(growable: false),
    );
  }

  String _heading(InventoryUrgency urgency) {
    return switch (urgency) {
      InventoryUrgency.expired => 'Expired',
      InventoryUrgency.urgent => 'Expires within 7 days',
      InventoryUrgency.soon => 'Expires within 30 days',
      InventoryUrgency.fresh => 'Fresh',
    };
  }
}

class _InventoryFailure extends StatelessWidget {
  const _InventoryFailure({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        message,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    );
  }
}
