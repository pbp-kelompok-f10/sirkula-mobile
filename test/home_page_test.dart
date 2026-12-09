import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/features/home/home_page.dart';
import 'package:sirkula_mobile/features/marketplace/marketplace_page.dart';
import 'package:sirkula_mobile/features/home/widgets/wardrobe_promo_card.dart';

const _products = [
  {
    'id': 1,
    'listing_type': 'BARTER',
    'name': 'Jaket Barter',
    'price': null,
    'image': null,
    'created_at': '2026-11-01T00:00:00Z',
  },
  {
    'id': 2,
    'listing_type': 'THRIFT',
    'name': 'Kemeja Thrift',
    'price': '150000',
    'image': null,
    'created_at': '2026-11-10T00:00:00Z',
  },
];

class FakeApiClient extends ApiClient {
  FakeApiClient({this.loggedIn = false});

  final bool loggedIn;
  final requestedPaths = <String>[];

  @override
  bool get isAuthenticated => loggedIn;

  @override
  Future<dynamic> get(String path) async {
    requestedPaths.add(path);
    if (path == 'accounts/profile/') return {'location': 'Depok, Jawa Barat'};
    if (path.startsWith('marketplace/map/locations/')) {
      return [
        {'name': 'Jakarta Pusat', 'slug': 'jakarta-pusat', 'address': 'DKI'},
      ];
    }
    if (path.contains('location=')) return [_products.last];
    return _products;
  }
}

Future<void> _pumpHome(
  WidgetTester tester,
  ApiClient api, {
  ValueChanged<HomeDestination>? onNavigate,
}) async {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: HomePage(api: api, onNavigate: onNavigate),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows sections with barter and thrift products', (tester) async {
    final api = FakeApiClient();
    addTearDown(api.dispose);
    await _pumpHome(tester, api);

    expect(find.text('Area Kamu: Semua area'), findsOneWidget);
    expect(find.text('Belanja Sesuai Kategori'), findsOneWidget);
    expect(find.text('Barter Terdekat'), findsOneWidget);
    expect(find.text('Thrift Terdekat'), findsOneWidget);
    expect(find.text('Rp 150.000'), findsWidgets);
    expect(find.text('Jaket Barter'), findsWidgets);
    expect(api.requestedPaths, ['marketplace/products/']);
  });

  testWidgets('uses the profile location to filter nearby products', (
    tester,
  ) async {
    final api = FakeApiClient(loggedIn: true);
    addTearDown(api.dispose);
    await _pumpHome(tester, api);

    expect(find.text('Area Kamu: Depok, Jawa Barat'), findsOneWidget);
    expect(
      api.requestedPaths,
      contains('marketplace/products/?location=Depok'),
    );
    expect(find.text('Belum ada barang barter di area ini.'), findsOneWidget);
  });

  testWidgets('feed tabs switch between Untuk Kamu and all products', (
    tester,
  ) async {
    final api = FakeApiClient();
    addTearDown(api.dispose);
    await _pumpHome(tester, api);

    expect(find.byType(WardrobePromoCard), findsOneWidget);
    await tester.tap(find.text('All Recommend Products'));
    await tester.pumpAndSettle();
    expect(find.byType(WardrobePromoCard), findsNothing);
    expect(find.text('Kemeja Thrift'), findsWidgets);
  });

  testWidgets('banner and buttons open other modules', (tester) async {
    final api = FakeApiClient();
    addTearDown(api.dispose);
    final opened = <HomeDestination>[];
    await _pumpHome(tester, api, onNavigate: opened.add);

    await tester.tap(find.text('Jelajahi sekarang'));
    await tester.tap(find.byTooltip('Discovery Map'));
    await tester.tap(find.byTooltip('Keranjang'));
    await tester.tap(find.text('Buka Wardrobe  →'));
    expect(opened, [
      HomeDestination.marketplace,
      HomeDestination.discovery,
      HomeDestination.cart,
      HomeDestination.wardrobe,
    ]);
  });

  testWidgets('search opens marketplace results with the keyword', (
    tester,
  ) async {
    final api = FakeApiClient();
    addTearDown(api.dispose);
    await _pumpHome(tester, api);

    await tester.enterText(find.byType(TextField), 'jaket');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.byType(MarketplacePage), findsOneWidget);
    expect(api.requestedPaths, contains('marketplace/products/?q=jaket'));
  });

  testWidgets('changing area reloads nearby products', (tester) async {
    final api = FakeApiClient();
    addTearDown(api.dispose);
    await _pumpHome(tester, api);

    await tester.tap(find.text('Ubah'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jakarta Pusat'));
    await tester.pumpAndSettle();

    expect(find.text('Area Kamu: Jakarta Pusat'), findsOneWidget);
    expect(
      api.requestedPaths,
      contains('marketplace/products/?location=Jakarta+Pusat'),
    );
  });
}
