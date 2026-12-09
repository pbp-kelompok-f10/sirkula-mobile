import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirkula_mobile/core/theme/sirkula_theme.dart';
import 'package:sirkula_mobile/features/marketplace/marketplace_page.dart';
import 'package:sirkula_mobile/features/marketplace/product_detail_page.dart';
import 'package:sirkula_mobile/features/marketplace/product_form_page.dart';
import 'package:sirkula_mobile/features/marketplace/marketplace_models.dart';
import 'package:sirkula_mobile/features/marketplace/seller_products_page.dart';
import 'package:sirkula_mobile/features/transactions/cart_page.dart';

import 'helpers/fake_image_picker.dart';
import 'marketplace_test.dart';

Future<MockMarketplaceApiClient> _pump(
  WidgetTester tester,
  Widget Function(MockMarketplaceApiClient api) home, {
  bool authenticated = true,
  void Function(MockMarketplaceApiClient api)? setUp,
}) async {
  tester.view.physicalSize = const Size(430, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final api = MockMarketplaceApiClient(authenticated: authenticated);
  addTearDown(api.dispose);
  setUp?.call(api);
  await tester.pumpWidget(MaterialApp(home: home(api)));
  await tester.pumpAndSettle();
  return api;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Map<String, dynamic> _barterProduct(int id, String name) => {
  'id': id,
  'seller': 10,
  'seller_username': 'zayyan',
  'listing_type': 'BARTER',
  'name': name,
  'brand': '',
  'size': 'M',
  'price': '0',
  'image': '',
  'description': '',
  'usage_duration': '',
  'barter_reason': '',
  'barter_wanted': '',
  'barter_wanted_list': <String>[],
  'location': 'Depok',
  'is_available': true,
  'gallery': <Map<String, dynamic>>[],
};

void main() {
  group('MarketplacePage', () {
    testWidgets('searches by keyword and cycles the sort order', (
      tester,
    ) async {
      final api = await _pump(tester, (api) => MarketplacePage(api: api));
      api.requestedPaths.clear();

      await tester.enterText(
        find.widgetWithText(TextField, 'Cari baju, thrift atau barter...'),
        'jaket',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(api.requestedPaths.any((p) => p.contains('q=jaket')), isTrue);

      await _tap(tester, find.text('Terbaru'));
      expect(api.requestedPaths.last, contains('sort=price_asc'));
      await _tap(tester, find.text('Termurah'));
      expect(api.requestedPaths.last, contains('sort=price_desc'));
      await _tap(tester, find.text('Termahal'));
      expect(api.requestedPaths.last.contains('sort='), isFalse);
    });

    testWidgets('starts with the initial query from the home page', (
      tester,
    ) async {
      final api = await _pump(
        tester,
        (api) => MarketplacePage(api: api, initialQuery: 'denim'),
      );
      expect(api.requestedPaths.any((p) => p.contains('q=denim')), isTrue);
    });

    testWidgets('shows an error and recovers when retried', (tester) async {
      final api = await _pump(
        tester,
        (api) => MarketplacePage(api: api),
        setUp: (api) => api.failCatalog = true,
      );
      expect(find.textContaining('tidak dapat dimuat'), findsOneWidget);

      api.failCatalog = false;
      await _tap(tester, find.text('Coba lagi'));
      expect(find.text('Tracksuit Jacket'), findsOneWidget);
    });

    testWidgets('opens the seller page and the cart', (tester) async {
      await _pump(tester, (api) => MarketplacePage(api: api));

      await _tap(tester, find.byKey(const Key('marketplace-seller-button')));
      expect(find.byType(SellerProductsPage), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await _tap(tester, find.byKey(const Key('marketplace-cart-button')));
      expect(find.byType(CartPage), findsOneWidget);
    });
  });

  group('ProductDetailPage', () {
    testWidgets('shows an error and recovers when retried', (tester) async {
      final api = await _pump(
        tester,
        (api) => ProductDetailPage(api: api, productId: 1),
        setUp: (api) => api.failCatalog = true,
      );
      expect(find.textContaining('tidak dapat dimuat'), findsOneWidget);

      api.failCatalog = false;
      await _tap(tester, find.text('Coba lagi'));
      expect(find.text('Tracksuit Jacket'), findsOneWidget);
    });

    testWidgets('guests are asked to log in before adding to the cart', (
      tester,
    ) async {
      final api = await _pump(
        tester,
        (api) => ProductDetailPage(api: api, productId: 1),
        authenticated: false,
      );

      await _tap(tester, find.text('+ Keranjang'));

      expect(find.textContaining('Silakan login'), findsOneWidget);
      expect(
        api.requestedPaths,
        isNot(contains('POST:transactions/cart/items/1/')),
      );
    });

    testWidgets('opens the cart from the app bar and from the snackbar', (
      tester,
    ) async {
      await _pump(tester, (api) => ProductDetailPage(api: api, productId: 1));

      await _tap(tester, find.text('+ Keranjang'));
      await _tap(tester, find.text('Lihat'));
      expect(find.byType(CartPage), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      await _tap(tester, find.byTooltip('Keranjang'));
      expect(find.byType(CartPage), findsOneWidget);
    });

    testWidgets('thrift products offer "Lihat Keranjang" as the main action', (
      tester,
    ) async {
      await _pump(tester, (api) => ProductDetailPage(api: api, productId: 1));

      await _tap(tester, find.text('Lihat Keranjang'));
      expect(find.byType(CartPage), findsOneWidget);
    });

    testWidgets('renders with the app theme on a narrow phone', (tester) async {
      tester.view.physicalSize = const Size(360, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final api = MockMarketplaceApiClient();
      addTearDown(api.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: SirkulaTheme.light,
          home: ProductDetailPage(api: api, productId: 1),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Tracksuit Jacket'), findsWidgets);
      expect(find.text('Lihat Keranjang'), findsOneWidget);
      expect(find.text('+ Keranjang'), findsOneWidget);
      expect(find.text('Follow'), findsNothing);
    });

    testWidgets('own products hide buy and barter actions', (tester) async {
      final api = await _pump(
        tester,
        (api) => ProductDetailPage(api: api, productId: 1),
        setUp: (api) => api.username = 'zayyan',
      );

      expect(find.textContaining('Ini produkmu'), findsOneWidget);
      expect(find.text('+ Keranjang'), findsNothing);
      expect(find.text('Lihat Keranjang'), findsNothing);
      await _tap(tester, find.text('Kelola di Produk Saya'));
      expect(find.byType(SellerProductsPage), findsOneWidget);
      expect(
        api.requestedPaths,
        isNot(contains('POST:transactions/cart/items/1/')),
      );
    });

    testWidgets('barter products cannot be added to the cart', (tester) async {
      await _pump(tester, (api) => ProductDetailPage(api: api, productId: 2));

      final button = find.widgetWithText(OutlinedButton, '+ Keranjang');
      await tester.ensureVisible(button);
      expect(tester.widget<OutlinedButton>(button).onPressed, isNull);
    });

    testWidgets('guests are asked to log in before offering a barter', (
      tester,
    ) async {
      await _pump(
        tester,
        (api) => ProductDetailPage(api: api, productId: 2),
        authenticated: false,
      );

      await _tap(tester, find.text('Hubungi Pemilik'));
      expect(find.textContaining('Login diperlukan'), findsOneWidget);
    });

    testWidgets('needs one of your own barter products to offer a swap', (
      tester,
    ) async {
      await _pump(tester, (api) => ProductDetailPage(api: api, productId: 2));

      await _tap(tester, find.text('Hubungi Pemilik'));

      expect(
        find.textContaining('Tambahkan produk bertipe Barter'),
        findsOneWidget,
      );
    });

    testWidgets('sends a barter offer with the chosen product and message', (
      tester,
    ) async {
      final api = await _pump(
        tester,
        (api) => ProductDetailPage(api: api, productId: 2),
        setUp: (api) => api.myProducts.add(_barterProduct(5, 'Kaos Hitam')),
      );

      await _tap(tester, find.text('Hubungi Pemilik'));
      expect(find.text('Ajukan Barter'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, ' Bisa COD ');
      await _tap(tester, find.text('Kirim Tawaran'));

      expect(api.requestedPaths, contains('POST:bartering/offers/'));
      expect(find.text('Tawaran barter berhasil dikirim!'), findsOneWidget);
    });

    testWidgets('cancelling the barter dialog sends nothing', (tester) async {
      final api = await _pump(
        tester,
        (api) => ProductDetailPage(api: api, productId: 2),
        setUp: (api) => api.myProducts.add(_barterProduct(5, 'Kaos Hitam')),
      );

      await _tap(tester, find.text('Hubungi Pemilik'));
      await _tap(tester, find.text('Batal'));

      expect(api.requestedPaths, isNot(contains('POST:bartering/offers/')));
    });
  });

  group('SellerProductsPage and ProductFormPage', () {
    testWidgets('guests see an empty list and no request is made', (
      tester,
    ) async {
      final api = await _pump(
        tester,
        (api) => SellerProductsPage(api: api),
        authenticated: false,
      );
      expect(api.requestedPaths, isEmpty);
    });

    testWidgets('edits an existing product', (tester) async {
      final api = await _pump(tester, (api) => SellerProductsPage(api: api));

      await _tap(tester, find.text('Edit').first);
      expect(find.text('Edit Produk'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Produk'),
        'Jaket Baru',
      );
      await _tap(tester, find.text('Simpan Produk'));

      expect(api.requestedPaths, contains('PATCH:marketplace/my/products/1/'));
      expect(api.myProducts.first['name'], 'Jaket Baru');
    });

    testWidgets('deletes a product only after confirmation', (tester) async {
      final api = await _pump(tester, (api) => SellerProductsPage(api: api));

      await _tap(tester, find.text('Hapus').first);
      expect(find.text('Hapus Produk?'), findsOneWidget);
      await _tap(tester, find.text('Batal'));
      expect(api.myProducts, hasLength(2));

      await _tap(tester, find.text('Hapus').first);
      await _tap(tester, find.widgetWithText(FilledButton, 'Hapus'));
      expect(api.myProducts, hasLength(1));
      expect(find.text('Produk berhasil dihapus.'), findsOneWidget);
    });

    testWidgets('validates the form and shows barter-only fields', (
      tester,
    ) async {
      final api = await _pump(tester, (api) => ProductFormPage(api: api));

      expect(find.text('Alasan Barter'), findsNothing);
      await _tap(tester, find.text('Simpan Produk'));
      expect(find.text('Masukkan harga berupa angka bulat.'), findsOneWidget);
      expect(api.requestedPaths, isEmpty);

      await tester.tap(find.text('Thrift'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Barter').last);
      await tester.pumpAndSettle();
      expect(find.text('Alasan Barter'), findsOneWidget);
      expect(find.text('Barang Barter yang Diterima'), findsOneWidget);
    });

    testWidgets('shows the server error when saving fails', (tester) async {
      await _pump(
        tester,
        (api) => ProductFormPage(api: api),
        setUp: (api) => api.failSave = true,
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Produk'),
        'Hoodie',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Harga (Rp)'),
        '100000',
      );
      await _tap(tester, find.text('Simpan Produk'));

      expect(find.textContaining('Nama produk sudah dipakai.'), findsOneWidget);
    });

    testWidgets('removes a gallery photo of an existing product', (
      tester,
    ) async {
      final product = MarketplaceProduct.fromJson({
        ..._barterProduct(1, 'Tracksuit Jacket'),
        'listing_type': 'THRIFT',
        'price': '150000',
        'gallery': [
          {'id': 31, 'image': '', 'order': 0},
        ],
      });
      final api = await _pump(
        tester,
        (api) => ProductFormPage(api: api, existing: product),
      );

      final delete = find.byIcon(Icons.close).first;
      await _tap(tester, delete);

      expect(
        api.requestedPaths,
        contains('DELETE:marketplace/my/products/1/images/31/'),
      );
    });

    group('photo picking', () {
      late FakeImagePicker picker;
      setUp(() => picker = installFakeImagePicker());

      testWidgets('uploads the chosen main photo together with the product', (
        tester,
      ) async {
        picker.willPickPng('foto.jpg');
        final api = await _pump(tester, (api) => ProductFormPage(api: api));

        await _tap(tester, find.text('Pilih Foto Utama'));
        expect(find.text('Ganti Foto (foto.jpg)'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nama Produk'),
          'Hoodie',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Harga (Rp)'),
          '100000',
        );
        await _tap(tester, find.text('Simpan Produk'));

        expect(api.multipartCalls, ['POST marketplace/my/products/ foto.jpg']);
      });

      testWidgets('keeps the form unchanged when picking is cancelled', (
        tester,
      ) async {
        picker.next = null;
        await _pump(tester, (api) => ProductFormPage(api: api));

        await _tap(tester, find.text('Pilih Foto Utama'));

        expect(picker.pickCount, 1);
        expect(find.text('Pilih Foto Utama'), findsOneWidget);
      });

      testWidgets('adds a gallery photo to an existing product', (
        tester,
      ) async {
        picker.willPick('galeri.png', 10);
        final product = MarketplaceProduct.fromJson({
          ..._barterProduct(1, 'Tracksuit Jacket'),
          'listing_type': 'THRIFT',
          'price': '150000',
        });
        final api = await _pump(
          tester,
          (api) => ProductFormPage(api: api, existing: product),
        );
        expect(find.byIcon(Icons.close), findsNothing);

        await _tap(tester, find.text('Tambah Foto'));

        expect(api.multipartCalls, [
          'POST marketplace/my/products/1/images/ galeri.png',
        ]);
        expect(find.byIcon(Icons.close), findsOneWidget);
      });

      testWidgets('shows the error when a gallery upload fails', (
        tester,
      ) async {
        picker.willPick('galeri.png', 10);
        final product = MarketplaceProduct.fromJson({
          ..._barterProduct(1, 'Tracksuit Jacket'),
          'listing_type': 'THRIFT',
          'price': '150000',
        });
        await _pump(
          tester,
          (api) => ProductFormPage(api: api, existing: product),
          setUp: (api) => api.failUpload = true,
        );

        await _tap(tester, find.text('Tambah Foto'));

        expect(find.text('Upload gagal.'), findsOneWidget);
        expect(find.byIcon(Icons.close), findsNothing);
      });
    });
  });
}
