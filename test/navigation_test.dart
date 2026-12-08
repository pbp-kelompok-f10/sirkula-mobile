import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/core/layout/layout.dart';
import 'package:sirkula_mobile/main.dart';

class FakeApiClient extends ApiClient {
  final requestedPaths = <String>[];

  @override
  Future<dynamic> get(String path) async {
    requestedPaths.add(path);
    if (path.startsWith('marketplace/map/nearby/')) {
      return <String, dynamic>{'listings': [], 'stores': []};
    }
    return <dynamic>[];
  }
}

void main() {
  testWidgets('bottom navbar switches between every tab', (tester) async {
    final api = FakeApiClient();
    addTearDown(api.dispose);
    await tester.pumpWidget(MaterialApp(home: AppShell(api: api)));
    await tester.pumpAndSettle();

    expect(api.requestedPaths, contains('marketplace/products/'));
    for (final label in ['Wardrobe', 'Barter', 'Thrift', 'Profile', 'Home']) {
      await tester.tap(find.byTooltip(label));
      await tester.pumpAndSettle();
      final nav = tester.widget<SirkulaBottomNav>(
        find.byType(SirkulaBottomNav),
      );
      expect(nav.items[nav.currentIndex].label, label);
    }
  });

  testWidgets('home opens Discovery Map and Marketplace with a back button', (
    tester,
  ) async {
    final api = FakeApiClient();
    addTearDown(api.dispose);
    await tester.pumpWidget(MaterialApp(home: AppShell(api: api)));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Discovery Map'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(SirkulaHeader, 'Discovery Map'), findsOneWidget);
    expect(api.requestedPaths, contains('marketplace/map/locations/'));

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jelajahi sekarang'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(SirkulaHeader, 'Marketplace'), findsOneWidget);
  });
}
