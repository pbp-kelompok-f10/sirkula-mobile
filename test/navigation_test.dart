import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirkula_mobile/features/marketplace/marketplace_page.dart';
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
    // Marketplace memakai header "Shop" sendiri, tanpa header ganda.
    expect(find.byType(MarketplacePage), findsOneWidget);
    expect(find.byType(SirkulaHeader), findsNothing);
    expect(find.text('Shop'), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.byType(MarketplacePage), findsNothing);
  });

  testWidgets('profile and wardrobe tabs have a single header', (tester) async {
    final api = _SignedInApiClient();
    addTearDown(api.dispose);
    await tester.pumpWidget(MaterialApp(home: AppShell(api: api)));
    await tester.pumpAndSettle();

    await _openTab(tester, 'Profile');
    expect(find.byType(SirkulaHeader), findsNothing);
    expect(find.text('Profile Saya'), findsOneWidget);
    expect(find.text('Suka thrift.'), findsOneWidget);

    await _openTab(tester, 'Wardrobe');
    expect(find.byType(SirkulaHeader), findsNothing);
    await tester.tap(find.byTooltip('Buka profil'));
    await tester.pumpAndSettle();
    expect(_currentTab(tester), 4);
  });

  testWidgets('profile menu rows open their tabs and pages', (tester) async {
    tester.view.physicalSize = const Size(430, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final api = _SignedInApiClient();
    addTearDown(api.dispose);
    await tester.pumpWidget(MaterialApp(home: AppShell(api: api)));
    await tester.pumpAndSettle();

    for (final (label, tab) in [
      ('Lemari virtual', 1),
      ('Ajuan barter', 2),
      ('Pesanan thrift', 3),
    ]) {
      await _openTab(tester, 'Profile');
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(_currentTab(tester), tab, reason: label);
    }

    await _openTab(tester, 'Profile');
    await tester.tap(find.text('Keamanan akun'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(SirkulaHeader, 'Keamanan akun'), findsOneWidget);
    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tentang Sirkula'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Kelompok F10'), findsOneWidget);
    Navigator.of(tester.element(find.textContaining('Kelompok F10'))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Informasi pribadi'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Profil'), findsOneWidget);
  });
}

class _SignedInApiClient extends FakeApiClient {
  @override
  bool get isAuthenticated => true;

  @override
  Future<dynamic> get(String path) async {
    if (path == 'accounts/profile/') {
      requestedPaths.add(path);
      return <String, dynamic>{
        'username': 'budi',
        'display_name': 'Budi',
        'bio': 'Suka thrift.',
        'location': 'Depok',
      };
    }
    return super.get(path);
  }
}

Future<void> _openTab(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip(label));
  await tester.pumpAndSettle();
}

int _currentTab(WidgetTester tester) =>
    tester.widget<SirkulaBottomNav>(find.byType(SirkulaBottomNav)).currentIndex;
