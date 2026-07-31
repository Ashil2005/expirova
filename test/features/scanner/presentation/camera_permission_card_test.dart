import 'package:expiro/core/permissions/app_permission_status.dart';
import 'package:expiro/features/scanner/presentation/camera_permission_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('denied camera access explains the rationale before requesting', (
    WidgetTester tester,
  ) async {
    var requests = 0;
    await tester.pumpWidget(
      _host(
        status: AppPermissionStatus.denied,
        onRequest: () => requests += 1,
        onOpenSettings: () {},
      ),
    );

    expect(find.textContaining('needs camera access'), findsOneWidget);
    expect(find.text('Allow camera'), findsOneWidget);
    await tester.tap(find.text('Allow camera'));

    expect(requests, 1);
  });

  testWidgets(
    'permanently denied camera access offers settings instead of a prompt',
    (WidgetTester tester) async {
      var settingsOpens = 0;
      await tester.pumpWidget(
        _host(
          status: AppPermissionStatus.permanentlyDenied,
          onRequest: () {},
          onOpenSettings: () => settingsOpens += 1,
        ),
      );

      expect(
        find.textContaining('blocked in Android settings'),
        findsOneWidget,
      );
      expect(find.text('Open app settings'), findsOneWidget);
      await tester.tap(find.text('Open app settings'));

      expect(settingsOpens, 1);
    },
  );
}

Widget _host({
  required AppPermissionStatus status,
  required VoidCallback onRequest,
  required VoidCallback onOpenSettings,
}) {
  return MaterialApp(
    home: Scaffold(
      body: CameraPermissionCard(
        status: status,
        isRequesting: false,
        onRequest: onRequest,
        onOpenSettings: onOpenSettings,
      ),
    ),
  );
}
