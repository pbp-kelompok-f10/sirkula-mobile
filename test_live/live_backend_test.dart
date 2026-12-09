// Tes integrasi ke backend asli (PWS atau Django lokal).
//
// Tidak ikut `flutter test` biasa. Jalankan dengan dua akun uji:
//
//   flutter test test_live --dart-define=LIVE_EMAIL_1=... \
//     --dart-define=LIVE_EMAIL_2=... --dart-define=LIVE_PASSWORD=... \
//     [--dart-define=LIVE_PREVIEW=true] [--dart-define=API_BASE_URL=...]
//
// Tes membuat data sungguhan (produk, barter, pesanan, pakaian, outfit) atas
// nama akun uji, lalu menghapus produk, pakaian, dan tempat tersimpan di
// akhir. Barter dan pesanan tidak punya endpoint hapus, jadi tetap ada.
// LIVE_PREVIEW=true juga membuat satu gambar preview AI (memakai kuota).
@Timeout(Duration(minutes: 4))
library;

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/features/discovery/discovery_repository.dart';
import 'package:sirkula_mobile/features/marketplace/marketplace_models.dart';
import 'package:sirkula_mobile/features/marketplace/marketplace_repository.dart';
import 'package:sirkula_mobile/features/stylist/outfit_result.dart';
import 'package:sirkula_mobile/features/transactions/data/transactions_repository.dart';

import 'png_fixture.dart';

const _email1 = String.fromEnvironment('LIVE_EMAIL_1');
const _email2 = String.fromEnvironment('LIVE_EMAIL_2');
const _password = String.fromEnvironment('LIVE_PASSWORD');
const _withPreview = bool.fromEnvironment('LIVE_PREVIEW');

final _run = DateTime.now().millisecondsSinceEpoch.toRadixString(36);

List<dynamic> _list(dynamic data) =>
    data is List ? data : (data as Map)['results'] as List;

String _uuid(int seed) {
  final hex = (DateTime.now().microsecondsSinceEpoch + seed)
      .toRadixString(16)
      .padLeft(12, '0');
  return '00000000-0000-4000-8000-${hex.substring(hex.length - 12)}';
}

void main() {
  if (_email1.isEmpty || _email2.isEmpty || _password.isEmpty) {
    test('live backend', () {}, skip: 'Isi LIVE_EMAIL_1/2 dan LIVE_PASSWORD.');
    return;
  }

  // ignore: invalid_use_of_visible_for_testing_member
  FlutterSecureStorage.setMockInitialValues({});
  // Satu akun pemilik produk target, satu akun pengaju barter dan pembeli.
  final seller = ApiClient();
  final buyer = ApiClient();
  final sellerMarket = MarketplaceRepository(seller);
  final buyerMarket = MarketplaceRepository(buyer);

  final createdProducts = <(ApiClient, int)>[];
  final createdWardrobe = <int>[];
  final createdPlaces = <int>[];

  tearDownAll(() async {
    for (final (api, id) in createdProducts) {
      try {
        await MarketplaceRepository(api).deleteProduct(id);
      } catch (_) {}
    }
    for (final id in createdWardrobe) {
      try {
        await seller.deleteWardrobeItem(id);
      } catch (_) {}
    }
    for (final id in createdPlaces) {
      try {
        await DiscoveryRepository(seller).deleteSavedPlace(id);
      } catch (_) {}
    }
  });

  Future<MarketplaceProduct> createProduct(
    ApiClient api, {
    required String type,
    required String name,
  }) async {
    final product = await MarketplaceRepository(api).saveProduct(
      listingType: type,
      name: '$name $_run',
      brand: 'Uji',
      size: 'M',
      price: type == 'THRIFT' ? '25000' : '',
      description: 'Produk uji integrasi otomatis.',
      usageDuration: '3 bulan',
      barterReason: type == 'BARTER' ? 'Uji barter' : '',
      barterWanted: type == 'BARTER' ? 'Apa saja' : '',
      location: 'Depok',
      isAvailable: true,
      imageBytes: tshirtPng(0x2e6b4f),
      imageFilename: 'produk.png',
    );
    createdProducts.add((api, product.id));
    return product;
  }

  group('auth', () {
    test('both accounts log in and read their profile', () async {
      await seller.login(_email1, _password);
      await buyer.login(_email2, _password);
      expect(seller.isAuthenticated && buyer.isAuthenticated, isTrue);
      final profile = await seller.get('accounts/profile/') as Map;
      expect(profile['email'], _email1);
    });

    test('a wrong password shows the login error', () async {
      final guest = ApiClient();
      await expectLater(
        guest.login(_email1, 'salah-$_run'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Email atau kata sandi tidak valid.',
          ),
        ),
      );
    });

    test('registering an existing email is rejected clearly', () async {
      final guest = ApiClient();
      await expectLater(
        guest.post('accounts/register/', {
          'full_name': 'Penguji',
          'email': _email1,
          'password': _password,
        }),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Email ini sudah terdaftar.',
          ),
        ),
      );
    });
  });

  group('marketplace', () {
    late MarketplaceProduct thrift;

    test(
      'creates a product with a photo and finds it in the catalog',
      () async {
        thrift = await createProduct(
          seller,
          type: 'THRIFT',
          name: 'Kemeja Uji',
        );
        expect(thrift.image, isNotEmpty);

        final found = await buyerMarket.fetchCatalog(
          MarketplaceFilter(query: _run, listingType: 'THRIFT'),
        );
        expect(found.map((p) => p.id), contains(thrift.id));

        final detail = await buyerMarket.fetchProductDetail(thrift.id);
        expect(detail.name, 'Kemeja Uji $_run');
        expect(detail.price, 25000);
      },
    );

    test('the seller edits and lists the product', () async {
      final edited = await sellerMarket.saveProduct(
        id: thrift.id,
        listingType: 'THRIFT',
        name: 'Kemeja Uji Baru $_run',
        brand: 'Uji',
        size: 'L',
        price: '30000',
        description: 'Diperbarui.',
        usageDuration: '3 bulan',
        barterReason: '',
        barterWanted: '',
        location: 'Depok',
        isAvailable: true,
      );
      expect(edited.size, 'L');
      final mine = await sellerMarket.fetchMyProducts();
      expect(mine.map((p) => p.id), contains(thrift.id));
    });

    test(
      'cart, checkout paid at once, payment check and order status',
      () async {
        final repo = TransactionsRepository(buyer);
        await repo.addToCart(thrift.id);
        final cart = await repo.fetchCart();
        expect(cart.map((e) => '${e.product['id']}'), contains('${thrift.id}'));

        final order = await repo.checkout(
          selected: cart.where((e) => e.product['id'] == thrift.id).toList(),
          cart: cart,
          form: const CheckoutForm(
            address: 'Jl. Uji Integrasi No. 1, Depok',
            phoneNumber: '081234567890',
            purchaseMethod: 'COD',
            shippingMethod: 'REGULAR',
          ),
        );
        // Tanpa payment gateway: pesanan langsung lunas.
        expect(order['payment_status'], 'PAID');
        expect(order['paid_at'], isNotNull);
        expect(num.parse('${order['total']}'), 30000 + 2500 + 1000);

        final checked = await repo.checkPayment(order['id']);
        expect(checked['payment_status'], 'PAID');

        final sellerOrders = await TransactionsRepository(seller)
            .fetchOrders(role: 'seller');
        expect(sellerOrders.map((o) => o['id']), contains(order['id']));
        final confirmed = await TransactionsRepository(seller)
            .updateStatus(order['id'], 'CONFIRMED');
        expect(confirmed['status'], 'CONFIRMED');
        // Penjual tidak boleh melompati status.
        await expectLater(
          TransactionsRepository(seller).updateStatus(order['id'], 'COMPLETED'),
          throwsA(isA<ApiException>()),
        );
      },
    );
  });

  group('marketplace rules', () {
    test('own products cannot be bought and cancelling restocks', () async {
      final own = await createProduct(
        seller,
        type: 'THRIFT',
        name: 'Produk Sendiri',
      );
      await expectLater(
        TransactionsRepository(seller).addToCart(own.id),
        throwsA(isA<ApiException>()),
      );

      final repo = TransactionsRepository(buyer);
      await repo.addToCart(own.id);
      final cart = await repo.fetchCart();
      final order = await repo.checkout(
        selected: cart.where((e) => e.product['id'] == own.id).toList(),
        cart: cart,
        form: const CheckoutForm(
          address: 'Jl. Uji Batal No. 2, Depok',
          phoneNumber: '081234567890',
          purchaseMethod: 'COD',
          shippingMethod: 'REGULAR',
        ),
      );
      expect(
        (await buyerMarket.fetchProductDetail(own.id)).isAvailable,
        isFalse,
      );
      final cancelled = await TransactionsRepository(seller)
          .updateStatus(order['id'], 'CANCELLED');
      expect(cancelled['status'], 'CANCELLED');
      expect(
        (await buyerMarket.fetchProductDetail(own.id)).isAvailable,
        isTrue,
      );

      // Pembeli mendapat notifikasi perubahan status.
      final notes = _list(await buyer.get('transactions/notifications/'));
      expect(notes.cast<Map>().map((n) => n['order']), contains(order['id']));
    });

    test('password change validates the old password', () async {
      await expectLater(
        buyer.post('accounts/password/', {
          'old_password': 'bukan-password-ini',
          'new_password': 'Sandi-Baru-Uji-2026',
        }),
        throwsA(isA<ApiException>()),
      );
    });

    test('reviews say whether the user liked them', () async {
      final reviews = _list(await buyer.get('core/reviews/'));
      for (final review in reviews.cast<Map>()) {
        expect(review.containsKey('liked'), isTrue);
      }
    });

    test('address search goes through the backend geocoder', () async {
      final data = await buyer.get('marketplace/map/geocode/?q=Depok') as Map;
      expect(data['results'], isA<List>());
    });
  });

  group('bartering', () {
    test('full barter: offer, accept, MoU, shipping, receipt', () async {
      final target = await createProduct(
        seller,
        type: 'BARTER',
        name: 'Jaket Target',
      );
      final offered = await createProduct(
        buyer,
        type: 'BARTER',
        name: 'Sepatu Tawaran',
      );

      await buyerMarket.createBarterOffer(
        requestedProductId: target.id,
        offeredProductId: offered.id,
        message: 'Uji barter $_run',
      );
      final offers = _list(
        await buyer.get('bartering/offers/?direction=outgoing'),
      );
      final offer = offers.cast<Map>().firstWhere(
        (o) => o['requested_product'] == target.id,
      );
      // Kartu barter menampilkan nama, bukan id mentah.
      expect(offer['requested_product_name'], target.name);
      expect(offer['offered_product_name'], offered.name);
      final id = offer['id'];
      final path = 'bartering/offers/$id/';

      // Pengaju tidak boleh menerima tawarannya sendiri.
      await expectLater(
        buyer.post('${path}accept/', {}),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 403)),
      );
      await seller.post('${path}accept/', {});
      expect((await seller.get(path) as Map)['status'], 'ACCEPTED');

      // MoU wajib disetujui sebelum mengirim resi.
      await expectLater(
        buyer.post('${path}shipping/', {'tracking_number': 'JP$_run'}),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'mou_required'),
        ),
      );
      for (final api in [buyer, seller]) {
        await api.post('${path}agree_mou/', {});
      }
      final agreed = await seller.get(path) as Map;
      expect(agreed['proposer_mou_agreed_at'], isNotNull);
      expect(agreed['recipient_mou_agreed_at'], isNotNull);

      await buyer.post('${path}shipping/', {'tracking_number': 'JP$_run'});
      await seller.post('${path}shipping/', {'tracking_number': 'SC$_run'});
      expect((await seller.get(path) as Map)['status'], 'SHIPPING');

      await buyer.post('${path}received/', {});
      await seller.post('${path}received/', {});
      final done = await seller.get(path) as Map;
      expect(done['status'], 'COMPLETED');

      final transactions = _list(await buyer.get('bartering/transactions/'));
      final record = transactions.cast<Map>().firstWhere(
        (t) => t['offer'] == id,
      );
      expect(record['completed_at'], isNotNull);
    });
  });

  group('wardrobe and stylist', () {
    late int topId;
    late OutfitResult outfit;

    test('adds a top and trousers with photos, edits and reads them', () async {
      final categories = {
        for (final row in (await seller.get('wardrobe/categories/') as List))
          (row as Map)['name']: row['id'] as int,
      };
      final top = await seller.createWardrobeItem(
        name: 'Kaos Uji $_run',
        categoryId: categories['Kaos']!,
        photos: [(filename: 'kaos.png', bytes: tshirtPng(0x1f4e8c))],
      );
      final bottom = await seller.createWardrobeItem(
        name: 'Celana Uji $_run',
        categoryId: categories['Celana']!,
        photos: [(filename: 'celana.png', bytes: pantsPng(0x3b3b3b))],
      );
      topId = top['id'] as int;
      createdWardrobe.addAll([topId, bottom['id'] as int]);

      final updated = await seller.updateWardrobeItem(
        itemId: topId,
        name: 'Kaos Uji Biru $_run',
        categoryId: categories['Kaos']!,
        newPhotos: [(filename: 'kaos2.png', bytes: tshirtPng(0x2a5fa8))],
        deletePhotoIds: const [],
      );
      final images = updated['images'] as List;
      expect(images, hasLength(2));

      final removed = await seller.updateWardrobeItem(
        itemId: topId,
        name: 'Kaos Uji Biru $_run',
        categoryId: categories['Kaos']!,
        newPhotos: const [],
        deletePhotoIds: [(images.last as Map)['id'] as int],
      );
      expect(removed['images'] as List, hasLength(1));

      final photoId = ((removed['images'] as List).first as Map)['id'] as int;
      final bytes = await seller.getWardrobePhoto(photoId);
      expect(bytes.sublist(1, 4), 'PNG'.codeUnits);
    });

    test('matches best and random outfits through Django', () async {
      final best = OutfitResult.fromJson(
        await seller.matchOutfit(
          prompt: 'Outfit terbaik',
          requestKey: _uuid(1),
          recommendation: 'best',
        ),
      );
      expect(best.pieces, hasLength(2));
      expect(best.previewSupported, isTrue);

      final random = OutfitResult.fromJson(
        await seller.matchOutfit(
          prompt: 'Acak outfit',
          requestKey: _uuid(2),
          recommendation: 'random',
        ),
      );
      expect(random.pieces, hasLength(2));

      // Lanjutan percakapan menaikkan versi.
      outfit = OutfitResult.fromJson(
        await seller.matchOutfit(
          prompt: 'Untuk kuliah santai',
          requestKey: _uuid(3),
          conversationId: best.id,
          version: best.version,
        ),
      );
      expect(outfit.id, best.id);
      expect(outfit.version, best.version + 1);
      for (final piece in outfit.pieces) {
        expect(piece.photoId, isNotNull, reason: piece.name);
      }

      final history = (await seller.get('outfits/conversations/') as List)
          .map(OutfitResult.fromJson)
          .map((r) => r.id);
      expect(history, containsAll([best.id, random.id]));
      final detail = OutfitResult.fromJson(
        await seller.get('outfits/conversations/${outfit.id}/'),
      );
      expect(detail.version, outfit.version);
    });

    test('finds a partner for one chosen item (selected mode)', () async {
      final top = await seller.get('wardrobe/items/$topId/') as Map;
      final raw = await seller.matchOutfit(
        prompt: 'Pasangan untuk ${top['name']}',
        requestKey: _uuid(4),
        itemId: topId,
      );
      final result = OutfitResult.fromJson(raw);
      expect(result.pieces, hasLength(2));
      expect(result.pieces.map((p) => p.name), contains(top['name']));
    });

    test('an old version is rejected so the panel shows it as stale', () async {
      // Backend membalas 404 untuk versi lama; OutfitPreviewPanel
      // menampilkannya sebagai status `stale`.
      await expectLater(
        seller.getOutfitPreviewStatus(outfit.id, outfit.version - 1),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 404)),
      );
    });

    test(
      'generates the AI preview on request and downloads the PNG',
      () async {
        var status = await seller.getOutfitPreviewStatus(
          outfit.id,
          outfit.version,
        );
        expect(status, 'not_generated');
        status = await seller.generateOutfitPreview(outfit.id, outfit.version);
        final deadline = DateTime.now().add(const Duration(seconds: 90));
        while ({'queued', 'running'}.contains(status) &&
            DateTime.now().isBefore(deadline)) {
          await Future<void>.delayed(const Duration(seconds: 3));
          status = await seller.getOutfitPreviewStatus(
            outfit.id,
            outfit.version,
          );
        }
        expect(status, 'ready');
        final png = await seller.getOutfitPreviewImage(
          outfit.id,
          outfit.version,
        );
        expect(png.sublist(1, 4), 'PNG'.codeUnits);
        expect(png.length, greaterThan(10000));
      },
      skip: _withPreview
          ? false
          : 'Tambahkan LIVE_PREVIEW=true (memakai kuota).',
    );
  });

  group('map', () {
    test('locations, nearby, reverse geocode and saved places', () async {
      final repo = DiscoveryRepository(seller);
      final locations = await repo.fetchLocations();
      expect(locations, isNotEmpty);

      final nearby = await repo.fetchNearby(
        radiusKm: 5,
        locationSlug: locations.first.slug,
      );
      expect(nearby.center.label, locations.first.name);

      final label = await repo.reverseGeocode(-6.362512, 106.824331);
      expect(label, isNotEmpty);

      final place = await repo.createSavedPlace(
        name: 'Uji $_run',
        addressLabel: label,
        notes: '',
        latitude: -6.362512,
        longitude: 106.824331,
      );
      createdPlaces.add(place.id);
      expect(place.latitude, closeTo(-6.362512, 1e-6));
      expect(place.longitude, closeTo(106.824331, 1e-6));
    });
  });
}
