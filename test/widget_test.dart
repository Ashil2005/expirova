import 'package:expiro/app/expiro_app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('scanner entry point is visible at launch', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: ExpiroApp()));
    await tester.pumpAndSettle();

    expect(find.text('Recover expiry dates'), findsOneWidget);
  });
}
