import 'package:expiro/features/inventory/domain/inventory_urgency.dart';
import 'package:expiro/features/inventory/presentation/inventory_filter_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('urgency chips report the selected shelf-life filter', (
    WidgetTester tester,
  ) async {
    InventoryUrgency? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InventoryFilterBar(
            searchTerm: '',
            selectedUrgency: null,
            onSearchChanged: (String _) {},
            onUrgencyChanged: (InventoryUrgency? value) {
              selected = value;
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('< 7 days'));

    expect(selected, InventoryUrgency.urgent);
  });
}
