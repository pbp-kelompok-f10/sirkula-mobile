import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/core/layout/layout.dart';
import 'package:sirkula_mobile/features/home/home_page.dart';
import 'package:sirkula_mobile/features/profile/welcome_page.dart';
import 'package:sirkula_mobile/features/transactions/cart_page.dart';
import 'package:sirkula_mobile/main.dart';

class FakeSessionApi extends ApiClient {
  FakeSessionApi({this.loggedIn = false});

  bool loggedIn;

  @override
  bool get isAuthenticated => loggedIn;

  @override
  Future<void> restoreSession() async {}

  void setLoggedIn(bool value) {
    loggedIn = value;
    notifyListeners();
  }

  @override
  Future<dynamic> get(String path) async {
    if (path == 'accounts/profile/') return {'location': 'Depok, Jawa Barat'};
    if (path.startsWith('marketplace/map/nearby/')) {
      return <String, dynamic>{'listings': [], 'stores': []};
    }
    if (path == 'transactions/cart/') {
      return <String, dynamic>{'items': [], 'total': '0'};
    }
    return <dynamic>[];
  }
}

Future<void> _pumpApp(
  WidgetTester tester,
  ApiClient api, {
  double height = 874,
}) async {
  tester.view.physicalSize = Size(402, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(SirkulaApp(api: api));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('guests land on the welcome page', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const SirkulaApp());
    await tester.pumpAndSettle();

    expect(find.byType(WelcomePage), findsOneWidget);
    expect(find.byType(AppShell), findsNothing);
  });

  testWidgets('a restored session goes straight to the app shell', (
    tester,
  ) async {
    final api = FakeSessionApi(loggedIn: true);
    addTearDown(api.dispose);
    await _pumpApp(tester, api);

    expect(find.byType(AppShell), findsOneWidget);
    expect(find.byType(WelcomePage), findsNothing);
  });

  testWidgets('logging in swaps the welcome page for the app shell and back', (
    tester,
  ) async {
    final api = FakeSessionApi();
    addTearDown(api.dispose);
    await _pumpApp(tester, api);
    expect(find.byType(WelcomePage), findsOneWidget);

    api.setLoggedIn(true);
    await tester.pumpAndSettle();
    expect(find.byType(AppShell), findsOneWidget);

    api.setLoggedIn(false);
    await tester.pumpAndSettle();
    expect(find.byType(WelcomePage), findsOneWidget);
    expect(find.byType(AppShell), findsNothing);
  });

  testWidgets('the cart icon on home opens the cart', (tester) async {
    final api = FakeSessionApi(loggedIn: true);
    addTearDown(api.dispose);
    await _pumpApp(tester, api);

    await tester.tap(find.byTooltip('Keranjang'));
    await tester.pumpAndSettle();

    expect(find.byType(CartPage), findsOneWidget);
  });

  testWidgets('the wardrobe promo on home switches to the wardrobe tab', (
    tester,
  ) async {
    final api = FakeSessionApi(loggedIn: true);
    addTearDown(api.dispose);
    // Layar tinggi supaya seluruh Beranda terbangun (sliver malas).
    await _pumpApp(tester, api, height: 3000);

    final promo = find.text('Buka Wardrobe  →');
    await tester.ensureVisible(promo);
    await tester.tap(promo);
    await tester.pumpAndSettle();

    final nav = tester.widget<SirkulaBottomNav>(find.byType(SirkulaBottomNav));
    expect(nav.items[nav.currentIndex].label, 'Wardrobe');
    expect(find.byType(HomePage), findsNothing);
  });
}
