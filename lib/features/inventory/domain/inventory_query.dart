import 'inventory_item.dart';
import 'inventory_urgency.dart';

/// Filters and orders inventory with a caller-owned clock for stable tests and predictable UI.
final class InventoryQuery {
  /// Creates a query from optional search text and urgency filters.
  const InventoryQuery({this.searchTerm = '', this.urgency});

  /// Matches barcode, product, and brand text without exposing persistence details to UI.
  final String searchTerm;

  /// Optionally limits the result to one shelf-life urgency group.
  final InventoryUrgency? urgency;

  /// Applies filtering and expiry-first urgency ordering without mutating repository results.
  List<InventoryItem> apply(List<InventoryItem> items, DateTime now) {
    final String normalizedSearch = searchTerm.trim().toLowerCase();
    final List<InventoryItem> matching = items
        .where(
          (InventoryItem item) =>
              (urgency == null || item.urgencyAt(now) == urgency) &&
              _matches(item, normalizedSearch),
        )
        .toList(growable: false);
    final List<InventoryItem> sorted = List<InventoryItem>.of(matching);
    sorted.sort((InventoryItem left, InventoryItem right) {
      final int urgencyOrder = _urgencyOrder(
        left.urgencyAt(now),
      ).compareTo(_urgencyOrder(right.urgencyAt(now)));
      if (urgencyOrder != 0) {
        return urgencyOrder;
      }
      return left.expiryAt.compareTo(right.expiryAt);
    });
    return sorted;
  }

  bool _matches(InventoryItem item, String normalizedSearch) {
    if (normalizedSearch.isEmpty) {
      return true;
    }
    return item.productName.toLowerCase().contains(normalizedSearch) ||
        item.barcode.toLowerCase().contains(normalizedSearch) ||
        (item.brand?.toLowerCase().contains(normalizedSearch) ?? false);
  }

  int _urgencyOrder(InventoryUrgency value) {
    return switch (value) {
      InventoryUrgency.expired => 0,
      InventoryUrgency.urgent => 1,
      InventoryUrgency.soon => 2,
      InventoryUrgency.fresh => 3,
    };
  }
}
