import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/features/marketplace/marketplace_page.dart';
import 'package:sirkula_mobile/features/marketplace/product_detail_page.dart';
import 'package:sirkula_mobile/features/marketplace/seller_products_page.dart';

class MockMarketplaceApiClient extends ApiClient {
  MockMarketplaceApiClient({this.authenticated = true});

  bool authenticated;
  String? username;
  bool failCatalog = false;
  bool failSave = false;
  bool failUpload = false;
  final multipartCalls = <String>[];
  final List<String> requestedPaths = <String>[];
  final List<Map<String, dynamic>> myProducts = <Map<String, dynamic>>[
    {
      'id': 1,
      'seller': 10,
      'seller_username': 'zayyan',
      'listing_type': 'THRIFT',
      'name': 'Tracksuit Jacket',
      'brand': 'Sirkula',
      'size': 'L',
      'price': '150000',
      'image': '',
      'description': 'Jaket vintage kondisi mulus',
      'usage_duration': '3 bulan',
      'barter_reason': '',
      'barter_wanted': '',
      'barter_wanted_list': [],
      'location': 'Depok',
      'is_available': true,
      'gallery': [],
    },
    {
      'id': 2,
      'seller': 11,
      'seller_username': 'nadia',
      'listing_type': 'BARTER',
      'name': 'Kemeja Linen Oversize',
      'brand': 'Local',
      'size': 'M',
      'price': '0',
      'image': '',
      'description': 'Siap tukar dengan outer',
      'usage_duration': '2 bulan',
      'barter_reason': 'Ukuran kebesaran',
      'barter_wanted': 'Jaket Denim\nKaos Hitam',
      'barter_wanted_list': ['Jaket Denim', 'Kaos Hitam'],
      'location': 'Jakarta Selatan',
      'is_available': true,
      'gallery': [],
    },
  ];
  final List<int> cartIds = <int>[1];
  int _nextId = 3;

  @override
  bool get isAuthenticated => authenticated;

  @override
  Future<dynamic> get(String path) async {
    requestedPaths.add(path);
    if (path == 'accounts/profile/') {
      return username == null ? <String, dynamic>{} : {'username': username};
    }
    if (failCatalog && path.startsWith('marketplace/products/')) {
      throw const ApiException('Server mati');
    }
    if (path.startsWith('marketplace/products/1/')) {
      return myProducts.first;
    }
    if (path.startsWith('marketplace/products/2/')) {
      return myProducts[1];
    }
    if (path.startsWith('marketplace/products/')) {
      final uri = Uri.parse('https://example.com/$path');
      final type = uri.queryParameters['listing_type'];
      final items = type == null
          ? myProducts
          : myProducts.where((e) => e['listing_type'] == type).toList();
      return items;
    }
    if (path == 'marketplace/my/products/') {
      return List<Map<String, dynamic>>.from(myProducts);
    }
    if (path == 'transactions/cart/') {
      final items = myProducts.where((e) => cartIds.contains(e['id'])).toList();
      final total = items.fold<int>(
        0,
        (sum, e) => sum + int.parse(e['price'].toString()),
      );
      return {'items': items, 'total': '$total'};
    }
    if (path.startsWith('bartering/offers/')) {
      return [
        {
          'id': 9,
          'status': 'PENDING',
          'requested_product_name': 'Kemeja Linen Oversize',
          'offered_product_name': 'Kaos Hitam',
          'recipient_username': 'nadia',
        },
      ];
    }
    return <dynamic>[];
  }

  @override
  Future<dynamic> post(String path, Map<String, dynamic> data) async {
    requestedPaths.add('POST:$path');
    if (failSave && path == 'marketplace/my/products/') {
      throw const ApiException('Nama produk sudah dipakai.');
    }
    if (path.startsWith('transactions/cart/items/')) {
      final id = int.parse(path.split('/').where((s) => s.isNotEmpty).last);
      if (!cartIds.contains(id)) cartIds.add(id);
      return null;
    }
    if (path == 'marketplace/my/products/') {
      final created = {
        'id': _nextId++,
        'seller': 10,
        'seller_username': 'zayyan',
        'listing_type': data['listing_type'] ?? 'THRIFT',
        'name': data['name'],
        'brand': data['brand'] ?? '',
        'size': data['size'] ?? '',
        'price': data['price']?.toString() ?? '0',
        'image': '',
        'description': data['description'] ?? '',
        'usage_duration': data['usage_duration'] ?? '',
        'barter_reason': data['barter_reason'] ?? '',
        'barter_wanted': data['barter_wanted'] ?? '',
        'barter_wanted_list': const [],
        'location': data['location'] ?? '',
        'is_available': data['is_available'] ?? true,
        'gallery': const [],
      };
      myProducts.add(created);
      return created;
    }
    if (path == 'transactions/checkout/') {
      cartIds.clear();
      return {'id': 99, 'status': 'PENDING'};
    }
    return <String, dynamic>{};
  }

  @override
  Future<dynamic> sendMultipart(
    String method,
    String path, {
    Map<String, String> fields = const {},
    List<http.MultipartFile> files = const [],
  }) async {
    multipartCalls.add(
      '$method $path ${files.map((f) => f.filename).join(',')}',
    );
    if (failUpload) throw const ApiException('Upload gagal.');
    if (path.endsWith('/images/')) {
      return {'id': 99, 'image': '', 'order': 1};
    }
    return {
      ...myProducts.first,
      'id': _nextId++,
      'name': fields['name'] ?? 'Produk',
    };
  }

  @override
  Future<dynamic> patch(String path, Map<String, dynamic> data) async {
    requestedPaths.add('PATCH:$path');
    final id = int.parse(path.split('/').where((s) => s.isNotEmpty).last);
    final index = myProducts.indexWhere((e) => e['id'] == id);
    if (index >= 0) {
      myProducts[index] = {...myProducts[index], ...data};
      return myProducts[index];
    }
    return <String, dynamic>{};
  }

  @override
  Future<dynamic> delete(String path) async {
    requestedPaths.add('DELETE:$path');
    if (path.contains('/images/')) return null;
    final id = int.parse(path.split('/').where((s) => s.isNotEmpty).last);
    if (path.startsWith('transactions/cart/items/')) {
      cartIds.remove(id);
    } else if (path.startsWith('marketplace/my/products/')) {
      myProducts.removeWhere((e) => e['id'] == id);
    }
    return null;
  }
}

void main() {
  testWidgets(
    'shop renders products, toggles Barter filter, and opens filter sheet',
    (tester) async {
      tester.view.physicalSize = const Size(430, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final api = MockMarketplaceApiClient();
      addTearDown(api.dispose);

      await tester.pumpWidget(MaterialApp(home: MarketplacePage(api: api)));
      await tester.pumpAndSettle();

      expect(find.text('Shop'), findsOneWidget);
      expect(find.text('Pilihan di dekatmu'), findsOneWidget);
      expect(find.text('2 barang'), findsOneWidget);
      expect(find.text('Tracksuit Jacket'), findsOneWidget);

      await tester.tap(find.text('Barter').first);
      await tester.pumpAndSettle();
      expect(
        api.requestedPaths.any((p) => p.contains('listing_type=BARTER')),
        isTrue,
      );
      expect(find.text('Kemeja Linen Oversize'), findsOneWidget);

      await tester.tap(find.byKey(const Key('marketplace-filter-button')));
      await tester.pumpAndSettle();
      expect(find.text('Filter Produk'), findsOneWidget);
      await tester.tap(find.text('Terapkan Filter'));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'product detail displays specs, seller, and adds thrift to cart',
    (tester) async {
      tester.view.physicalSize = const Size(430, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final api = MockMarketplaceApiClient();
      addTearDown(api.dispose);

      await tester.pumpWidget(
        MaterialApp(home: ProductDetailPage(api: api, productId: 1)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tracksuit Jacket'), findsOneWidget);
      expect(find.text('Rp 150.000'), findsWidgets);
      expect(find.text('zayyan'), findsOneWidget);

      await tester.tap(find.text('+ Keranjang'));
      await tester.pumpAndSettle();
      expect(api.requestedPaths, contains('POST:transactions/cart/items/1/'));
    },
  );

  testWidgets('seller products page creates, toggles, and deletes product', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final api = MockMarketplaceApiClient();
    addTearDown(api.dispose);

    await tester.pumpWidget(MaterialApp(home: SellerProductsPage(api: api)));
    await tester.pumpAndSettle();

    expect(find.text('Produk Saya'), findsOneWidget);
    expect(find.text('Tracksuit Jacket'), findsOneWidget);

    await tester.tap(find.text('Nonaktifkan').first);
    await tester.pumpAndSettle();
    expect(api.myProducts.first['is_available'], isFalse);

    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();
    expect(find.text('Tambah Produk'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Produk'),
      'Hoodie Hijau',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Harga (Rp)'),
      '180000',
    );
    await tester.scrollUntilVisible(
      find.text('Simpan Produk'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan Produk'));
    await tester.pumpAndSettle();

    expect(find.text('Hoodie Hijau'), findsOneWidget);
  });
}
