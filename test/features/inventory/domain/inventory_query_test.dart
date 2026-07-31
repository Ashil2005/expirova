import 'package:expiro/features/inventory/domain/inventory_item.dart';
import 'package:expiro/features/inventory/domain/inventory_query.dart';
import 'package:expiro/features/inventory/domain/inventory_source.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final DateTime now = DateTime.utc(2026, 7, 31);

  InventoryItem item({
    required String id,
    required String name,
    required DateTime expiryAt,
    String barcode = '8901234567890',
  }) {
    return InventoryItem(
      id: id,
      barcode: barcode,
      productName: name,
      expiryAt: expiryAt,
      quantity: 1,
      confidence: 0.9,
      requiresConfirmation: false,
      source: InventorySource.mobileScan,
      createdAt: now,
      updatedAt: now,
    );
  }

  test('orders expired through fresh products by shelf-life urgency', () {
    final List<InventoryItem> result = const InventoryQuery()
        .apply(<InventoryItem>[
          item(
            id: 'fresh',
            name: 'Rice',
            expiryAt: now.add(const Duration(days: 60)),
          ),
          item(
            id: 'soon',
            name: 'Pasta',
            expiryAt: now.add(const Duration(days: 20)),
          ),
          item(
            id: 'expired',
            name: 'Yogurt',
            expiryAt: now.subtract(const Duration(days: 1)),
          ),
          item(
            id: 'urgent',
            name: 'Milk',
            expiryAt: now.add(const Duration(days: 4)),
          ),
        ], now);

    expect(result.map((InventoryItem value) => value.id), <String>[
      'expired',
      'urgent',
      'soon',
      'fresh',
    ]);
  });

  test(
    'filters across product, brand-independent barcode text, and urgency',
    () {
      final InventoryItem oralSalts = item(
        id: 'salts',
        name: 'Oral rehydration salts',
        barcode: '8901234567890',
        expiryAt: now.add(const Duration(days: 2)),
      );
      final InventoryItem rice = item(
        id: 'rice',
        name: 'Rice',
        barcode: '1112223334445',
        expiryAt: now.add(const Duration(days: 90)),
      );

      final List<InventoryItem> nameResult = const InventoryQuery(
        searchTerm: 'salts',
      ).apply(<InventoryItem>[oralSalts, rice], now);
      final List<InventoryItem> barcodeResult = const InventoryQuery(
        searchTerm: '222333',
      ).apply(<InventoryItem>[oralSalts, rice], now);

      expect(nameResult.single.id, 'salts');
      expect(barcodeResult.single.id, 'rice');
    },
  );
}
