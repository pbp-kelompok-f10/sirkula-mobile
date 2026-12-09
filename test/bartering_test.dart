import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/features/bartering/barter_mou_page.dart';
import 'package:sirkula_mobile/features/bartering/bartering_page.dart';
import 'package:sirkula_mobile/features/bartering/bartertransaction_detail_page.dart';
import 'package:sirkula_mobile/features/bartering/offer_detail_page.dart';

class FakeBarterApi extends ApiClient {
  FakeBarterApi({this.authenticated = true});

  final bool authenticated;
  String offerStatus = 'PENDING';
  Object? listError;
  Object? offerError;
  Object? postError;
  bool productsFail = false;
  bool myProductsFail = false;

  /// Kolom tambahan penawaran, misalnya nomor resi atau status diterima.
  Map<String, dynamic> offerExtra = {};

  /// Produk milik pengguna. Default: pengguna adalah pengaju (pemilik #1).
  List<Map<String, dynamic>> myProducts = [
    _product(1, 'Jaket Saya'),
    _product(4, 'Tas Terjual', available: false),
    _product(5, 'Kemeja Jual', type: 'THRIFT'),
  ];

  List<Map<String, dynamic>> barterCatalog = [
    _product(1, 'Jaket Saya'),
    _product(2, 'Sepatu Target'),
    _product(3, 'Topi Habis', available: false),
  ];

  List<Map<String, dynamic>> offers = [
    {
      'id': 5,
      'status': 'PENDING',
      'offered_product': 1,
      'requested_product': 2,
      'message': 'Tukar ya',
    },
  ];
  List<Map<String, dynamic>> transactions = [
    {
      'id': 9,
      'offer': 5,
      'created_at': '2026-11-01T08:00:00Z',
      'completed_at': null,
    },
  ];

  final gets = <String>[];
  final posts = <String, Map<String, dynamic>>{};

  static Map<String, dynamic> _product(
    int id,
    String name, {
    String type = 'BARTER',
    bool available = true,
  }) => {
    'id': id,
    'name': name,
    'listing_type': type,
    'is_available': available,
    'price': null,
  };

  void actAsRecipient() => myProducts = [_product(2, 'Sepatu Target')];

  @override
  bool get isAuthenticated => authenticated;

  Map<String, dynamic> get _offer => {
    'id': 5,
    'status': offerStatus,
    'offered_product': 1,
    'requested_product': 2,
    'message': 'Tukar ya',
    'created_at': '2026-11-01T08:00:00Z',
    ...offerExtra,
  };

  @override
  Future<dynamic> get(String path) async {
    gets.add(path);
    if (listError != null &&
        (path == 'bartering/offers/' || path == 'bartering/transactions/')) {
      throw listError!;
    }
    switch (path) {
      case 'bartering/offers/':
        return offers;
      case 'bartering/offers/?direction=incoming':
        return <dynamic>[];
      case 'bartering/offers/?direction=outgoing':
        return [
          {
            ...offers.first,
            'offered_product_name': 'Jaket Saya',
            'requested_product_name': 'Sepatu Target',
            'proposer_username': 'saya',
            'recipient_username': 'teman',
          },
        ];
      case 'bartering/transactions/':
        return transactions;
      case 'bartering/offers/5/':
        if (offerError != null) throw offerError!;
        return _offer;
      case 'bartering/transactions/9/':
        return transactions.first;
      case 'marketplace/products/1/':
        if (productsFail) throw const ApiException('Produk hilang');
        return {
          'id': 1,
          'name': 'Jaket Saya',
          'brand': 'Levis',
          'size': 'L',
          'barter_reason': 'Kekecilan',
          'usage_duration': '8 bulan',
        };
      case 'marketplace/products/2/':
        if (productsFail) throw const ApiException('Produk hilang');
        return {'id': 2, 'name': 'Sepatu Target', 'price': null};
      case 'marketplace/my/products/':
        if (myProductsFail) throw const ApiException('Gagal');
        return myProducts;
      case 'marketplace/products/?listing_type=BARTER':
        return {'results': barterCatalog};
    }
    throw ApiException('Tidak diharapkan: $path');
  }

  @override
  Future<dynamic> post(String path, Map<String, dynamic> data) async {
    if (postError != null) throw postError!;
    posts[path] = data;
    if (path.endsWith('/agree_mou/')) {
      final role = myProducts.any((p) => p['id'] == 1)
          ? 'proposer'
          : 'recipient';
      offerExtra = {
        ...offerExtra,
        '${role}_mou_agreed_at': '2026-12-09T08:00Z',
      };
    }
    // Tiru transisi status backend agar halaman memuat ulang status baru.
    offerStatus = switch (path.split('/').reversed.elementAt(1)) {
      'accept' => 'ACCEPTED',
      'reject' => 'REJECTED',
      'cancel' => 'CANCELLED',
      _ => offerStatus,
    };
    return <String, dynamic>{};
  }
}

Future<void> _pump(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(430, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: home));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  late FakeBarterApi api;

  setUp(() {
    api = FakeBarterApi();
    addTearDown(api.dispose);
  });

  group('BarteringPage', () {
    testWidgets('asks to log in when unauthenticated', (tester) async {
      final guest = FakeBarterApi(authenticated: false);
      addTearDown(guest.dispose);
      await _pump(tester, BarteringPage(api: guest));

      expect(find.text('Masuk untuk melihat barter'), findsOneWidget);
      expect(guest.gets, isEmpty);
      expect(find.text('Ajukan Barter'), findsNothing);
    });

    testWidgets('lists offers and transactions', (tester) async {
      await _pump(tester, BarteringPage(api: api));

      expect(find.text('Penawaran barter'), findsOneWidget);
      expect(find.text('Produk ditawarkan: #1'), findsOneWidget);
      expect(find.text('Transaksi barter'), findsOneWidget);
      expect(find.text('Transaksi #9'), findsOneWidget);
    });

    testWidgets('filters incoming/outgoing offers and shows names', (
      tester,
    ) async {
      await _pump(tester, BarteringPage(api: api));

      await _tap(tester, 'Masuk');
      expect(api.gets, contains('bartering/offers/?direction=incoming'));
      expect(find.text('Belum ada penawaran masuk.'), findsOneWidget);

      await _tap(tester, 'Keluar');
      expect(api.gets, contains('bartering/offers/?direction=outgoing'));
      expect(find.text('Produk ditawarkan: Jaket Saya'), findsOneWidget);
      expect(find.text('Produk diminta: Sepatu Target'), findsOneWidget);
      expect(find.text('Dari @saya ke @teman'), findsOneWidget);
    });

    testWidgets('shows an empty state when there is nothing yet', (
      tester,
    ) async {
      api.offers = [];
      api.transactions = [];
      await _pump(tester, BarteringPage(api: api));

      expect(find.text('Belum ada barter'), findsOneWidget);
    });

    testWidgets('shows an error and recovers on retry', (tester) async {
      api.listError = const ApiException('Server mati');
      await _pump(tester, BarteringPage(api: api));
      expect(find.text('Barter tidak dapat dimuat'), findsOneWidget);

      api.listError = null;
      await _tap(tester, 'Coba lagi');
      expect(find.text('Penawaran barter'), findsOneWidget);
    });

    testWidgets('opens offer and transaction detail pages', (tester) async {
      await _pump(tester, BarteringPage(api: api));

      await _tap(tester, 'Transaksi #9');
      expect(find.byType(TransactionDetailPage), findsOneWidget);
      expect(api.gets, contains('bartering/transactions/9/'));

      await tester.pageBack();
      await tester.pumpAndSettle();
      await _tap(tester, 'Produk ditawarkan: #1');
      expect(find.byType(OfferDetailPage), findsOneWidget);
      expect(api.gets, contains('bartering/offers/5/'));
    });

    testWidgets('creates an offer from the bottom sheet', (tester) async {
      await _pump(tester, BarteringPage(api: api));

      await _tap(tester, 'Ajukan Barter');
      expect(api.gets, contains('marketplace/my/products/'));
      expect(api.gets, contains('marketplace/products/?listing_type=BARTER'));

      await tester.enterText(find.byType(TextField).last, '  Mau tukar  ');
      await tester.pumpAndSettle();
      final submit = find.widgetWithText(
        ElevatedButton,
        'Kirim Penawaran Barter',
      );
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(api.posts['bartering/offers/'], {
        'offered_product': 1,
        'requested_product': 2,
        'message': 'Mau tukar',
      });
    });

    testWidgets('only offers available barter products on both sides', (
      tester,
    ) async {
      await _pump(tester, BarteringPage(api: api));
      await _tap(tester, 'Ajukan Barter');

      // Produk sendiri: hanya barter yang tersedia (#1). Target: produk barter
      // orang lain yang tersedia (#2), tanpa produk sendiri.
      await tester.tap(find.text('Jaket Saya'));
      await tester.pumpAndSettle();
      expect(find.text('Tas Terjual'), findsNothing);
      expect(find.text('Kemeja Jual'), findsNothing);
      await tester.tap(find.text('Jaket Saya').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sepatu Target'));
      await tester.pumpAndSettle();
      expect(find.text('Topi Habis'), findsNothing);
      expect(find.text('Jaket Saya'), findsOneWidget);
    });

    testWidgets('cannot submit without own barter products', (tester) async {
      api.myProducts = [
        FakeBarterApi._product(5, 'Kemeja Jual', type: 'THRIFT'),
      ];
      await _pump(tester, BarteringPage(api: api));
      await _tap(tester, 'Ajukan Barter');

      expect(
        find.text('Kamu belum memiliki produk barter yang tersedia.'),
        findsOneWidget,
      );
      final submit = find.widgetWithText(
        ElevatedButton,
        'Kirim Penawaran Barter',
      );
      expect(tester.widget<ElevatedButton>(submit).onPressed, isNull);
    });

    testWidgets('shows the backend error when the offer is rejected', (
      tester,
    ) async {
      api.postError = const ApiException(
        'Produk sedang digunakan dalam barter aktif.',
      );
      await _pump(tester, BarteringPage(api: api));
      await _tap(tester, 'Ajukan Barter');

      final submit = find.widgetWithText(
        ElevatedButton,
        'Kirim Penawaran Barter',
      );
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Gagal mengirim tawaran: Produk sedang digunakan dalam barter aktif.',
        ),
        findsOneWidget,
      );
      expect(find.text('Ajukan Penawaran Barter'), findsOneWidget);
    });
  });

  group('OfferDetailPage', () {
    testWidgets('shows both products, the message and specs', (tester) async {
      await _pump(tester, OfferDetailPage(api: api, offerId: 5));

      expect(find.text('Penawaran Barter #5'), findsOneWidget);
      expect(find.text('Menunggu keputusan'), findsOneWidget);
      expect(find.text('Jaket Saya'), findsOneWidget);
      expect(find.text('Sepatu Target'), findsOneWidget);
      expect(find.text('Tukar ya'), findsOneWidget);
      expect(find.text('Brand: Levis'), findsOneWidget);
      expect(find.text('Ukuran: L'), findsOneWidget);
      expect(find.text('Alasan Barter: Kekecilan'), findsOneWidget);
      expect(find.text('Durasi Pemakaian: 8 bulan'), findsOneWidget);
    });

    testWidgets('falls back to product ids when products cannot load', (
      tester,
    ) async {
      api.productsFail = true;
      await _pump(tester, OfferDetailPage(api: api, offerId: 5));

      expect(find.text('Produk #1'), findsOneWidget);
      expect(find.text('Produk #2'), findsOneWidget);
    });

    testWidgets('shows an error and recovers on retry', (tester) async {
      api.offerError = const ApiException('Tidak ditemukan');
      await _pump(tester, OfferDetailPage(api: api, offerId: 5));
      expect(
        find.text('Gagal memuat detail penawaran:\nTidak ditemukan'),
        findsOneWidget,
      );

      api.offerError = null;
      await _tap(tester, 'Coba lagi');
      expect(find.text('Jaket Saya'), findsOneWidget);
    });

    testWidgets('the proposer can only cancel a pending offer', (tester) async {
      await _pump(tester, OfferDetailPage(api: api, offerId: 5));

      expect(find.text('Terima'), findsNothing);
      expect(find.text('Tolak'), findsNothing);
      expect(find.text('Menunggu keputusan pemilik barang.'), findsOneWidget);

      await _tap(tester, 'Batalkan');
      expect(api.posts.keys, ['bartering/offers/5/cancel/']);
      expect(
        find.text('Pembatalan tawaran berhasil diproses.'),
        findsOneWidget,
      );
      expect(find.text('Dibatalkan'), findsOneWidget);
      expect(find.text('Batalkan'), findsNothing);
    });

    for (final (label, action, statusLabel) in [
      ('Terima', 'accept', 'Diterima'),
      ('Tolak', 'reject', 'Ditolak'),
    ]) {
      testWidgets('the recipient can "$label" a pending offer', (tester) async {
        api.actAsRecipient();
        await _pump(tester, OfferDetailPage(api: api, offerId: 5));
        expect(find.text('Batalkan'), findsNothing);

        await _tap(tester, label);

        expect(api.posts.keys, ['bartering/offers/5/$action/']);
        expect(find.text(statusLabel), findsOneWidget);
      });
    }

    testWidgets('shows every action when the role is unknown', (tester) async {
      api.myProductsFail = true;
      await _pump(tester, OfferDetailPage(api: api, offerId: 5));

      expect(find.text('Terima'), findsOneWidget);
      expect(find.text('Tolak'), findsOneWidget);
      expect(find.text('Batalkan'), findsOneWidget);
    });

    testWidgets('a failed action is reported', (tester) async {
      api.postError = const ApiException('Tidak diizinkan.');
      await _pump(tester, OfferDetailPage(api: api, offerId: 5));

      await _tap(tester, 'Batalkan');

      expect(
        find.text('Gagal memproses aksi: Tidak diizinkan.'),
        findsOneWidget,
      );
      expect(find.text('Batalkan'), findsOneWidget);
    });

    testWidgets('accepted offers send the tracking number', (tester) async {
      api.offerStatus = 'ACCEPTED';
      await _pump(tester, OfferDetailPage(api: api, offerId: 5));

      await _tap(tester, 'Konfirmasi Pengiriman (Input Resi)');
      expect(find.text('Input Nomor Resi Pengiriman'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Nomor Resi'),
        ' JP123 ',
      );
      await _tap(tester, 'Kirim Resi');

      expect(api.posts['bartering/offers/5/shipping/'], {
        'tracking_number': 'JP123',
      });
    });

    testWidgets('an empty or cancelled tracking number is not submitted', (
      tester,
    ) async {
      api.offerStatus = 'ACCEPTED';
      await _pump(tester, OfferDetailPage(api: api, offerId: 5));

      await _tap(tester, 'Konfirmasi Pengiriman (Input Resi)');
      await _tap(tester, 'Kirim Resi');
      await _tap(tester, 'Konfirmasi Pengiriman (Input Resi)');
      await _tap(tester, 'Batal');

      expect(api.posts, isEmpty);
    });

    testWidgets('after sending a tracking number it waits for the other', (
      tester,
    ) async {
      api
        ..offerStatus = 'ACCEPTED'
        ..offerExtra = {'proposer_tracking_number': 'JP123'};
      await _pump(tester, OfferDetailPage(api: api, offerId: 5));

      expect(find.text('Resi Pengaju: JP123'), findsOneWidget);
      expect(find.text('Resi Penerima: JP123'), findsNothing);
      expect(
        find.text('Resi Anda sudah terkirim. Menunggu resi dari pihak lain.'),
        findsOneWidget,
      );
      expect(find.text('Ubah Nomor Resi'), findsOneWidget);
    });

    testWidgets('the other party\'s tracking number does not count as mine', (
      tester,
    ) async {
      api
        ..offerStatus = 'ACCEPTED'
        ..offerExtra = {'recipient_tracking_number': 'SC999'};
      await _pump(tester, OfferDetailPage(api: api, offerId: 5));

      expect(find.text('Resi Penerima: SC999'), findsOneWidget);
      expect(find.text('Konfirmasi Pengiriman (Input Resi)'), findsOneWidget);
    });

    testWidgets('shipping offers can be confirmed as received', (tester) async {
      api.offerStatus = 'SHIPPING';
      await _pump(tester, OfferDetailPage(api: api, offerId: 5));

      await _tap(tester, 'Konfirmasi Barang Diterima');
      expect(api.posts.keys, contains('bartering/offers/5/received/'));
    });

    testWidgets('after confirming receipt it waits for the other party', (
      tester,
    ) async {
      api
        ..offerStatus = 'SHIPPING'
        ..actAsRecipient()
        ..offerExtra = {'recipient_received': true};
      await _pump(tester, OfferDetailPage(api: api, offerId: 5));

      expect(find.text('Konfirmasi Barang Diterima'), findsNothing);
      expect(
        find.text('Anda sudah mengonfirmasi penerimaan. Menunggu pihak lain.'),
        findsOneWidget,
      );
    });

    testWidgets('completed offers have no actions or MoU', (tester) async {
      api.offerStatus = 'COMPLETED';
      await _pump(tester, OfferDetailPage(api: api, offerId: 5));

      expect(find.text('Selesai'), findsOneWidget);
      expect(find.byType(ElevatedButton), findsNothing);
      expect(find.byType(OutlinedButton), findsNothing);
      expect(find.text('Surat Kesepakatan Barter (MoU)'), findsNothing);
    });

    testWidgets('the MoU can be read and agreed from the offer', (
      tester,
    ) async {
      api.offerStatus = 'ACCEPTED';
      await _pump(tester, OfferDetailPage(api: api, offerId: 5));

      await _tap(tester, 'Surat Kesepakatan Barter (MoU)');
      expect(find.byType(BarterMouPage), findsOneWidget);
      expect(find.text('Jaket Saya'), findsOneWidget);
      expect(find.text('Sepatu Target'), findsOneWidget);

      await _tap(tester, 'SAYA SETUJU DENGAN MOU INI');
      await _tap(tester, 'Simpan & Konfirmasi Persetujuan');

      expect(find.byType(BarterMouPage), findsNothing);
      expect(find.text('MoU Barter Telah Disetujui'), findsOneWidget);

      // Membuka ulang MoU yang sudah disetujui menampilkan tanda persetujuan.
      await _tap(tester, 'MoU Barter Telah Disetujui');
      expect(
        find.text(
          'Anda telah menyetujui ketentuan MoU untuk penawaran barter ini.',
        ),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('MoU Barter Telah Disetujui'), findsOneWidget);
    });
  });

  group('OfferDetailPage with MoU stored by the backend', () {
    void backendMou(FakeBarterApi api, {String? proposer, String? recipient}) {
      api
        ..offerStatus = 'ACCEPTED'
        ..offerExtra = {
          'proposer_mou_agreed_at': proposer,
          'recipient_mou_agreed_at': recipient,
        };
    }

    Finder shipButton() => find.widgetWithText(
      ElevatedButton,
      'Konfirmasi Pengiriman (Input Resi)',
    );

    testWidgets('shipping is locked until the MoU is agreed and saved', (
      tester,
    ) async {
      backendMou(api);
      await _pump(tester, OfferDetailPage(api: api, offerId: 5));

      expect(
        find.text('Setujui MoU barter sebelum mengirim resi.'),
        findsOneWidget,
      );
      expect(tester.widget<ElevatedButton>(shipButton()).onPressed, isNull);

      await _tap(tester, 'Surat Kesepakatan Barter (MoU)');
      await _tap(tester, 'SAYA SETUJU DENGAN MOU INI');
      await _tap(tester, 'Simpan & Konfirmasi Persetujuan');

      expect(api.posts.keys, ['bartering/offers/5/agree_mou/']);
      expect(find.text('Persetujuan MoU berhasil diproses.'), findsOneWidget);
      expect(find.text('MoU Barter Telah Disetujui'), findsOneWidget);
      expect(tester.widget<ElevatedButton>(shipButton()).onPressed, isNotNull);
    });

    testWidgets('an MoU agreed earlier is read from the backend', (
      tester,
    ) async {
      backendMou(api, proposer: '2026-12-08T08:00:00Z');
      await _pump(tester, OfferDetailPage(api: api, offerId: 5));

      expect(find.text('MoU Barter Telah Disetujui'), findsOneWidget);
      expect(tester.widget<ElevatedButton>(shipButton()).onPressed, isNotNull);

      // Meninjau ulang tidak mengirim persetujuan kedua.
      await _tap(tester, 'MoU Barter Telah Disetujui');
      await _tap(tester, 'Simpan & Konfirmasi Persetujuan');
      expect(api.posts, isEmpty);
    });

    testWidgets('the other party\'s agreement does not unlock shipping', (
      tester,
    ) async {
      backendMou(api, recipient: '2026-12-08T08:00:00Z');
      await _pump(tester, OfferDetailPage(api: api, offerId: 5));

      expect(find.text('Surat Kesepakatan Barter (MoU)'), findsOneWidget);
      expect(tester.widget<ElevatedButton>(shipButton()).onPressed, isNull);
    });

    testWidgets('a failed agreement keeps shipping locked', (tester) async {
      backendMou(api);
      await _pump(tester, OfferDetailPage(api: api, offerId: 5));
      api.postError = const ApiException(
        'MoU hanya dapat disetujui sebelum pengiriman.',
      );

      await _tap(tester, 'Surat Kesepakatan Barter (MoU)');
      await _tap(tester, 'SAYA SETUJU DENGAN MOU INI');
      await _tap(tester, 'Simpan & Konfirmasi Persetujuan');

      expect(
        find.text(
          'Gagal memproses aksi: MoU hanya dapat disetujui sebelum pengiriman.',
        ),
        findsOneWidget,
      );
      expect(find.text('Surat Kesepakatan Barter (MoU)'), findsOneWidget);
      expect(tester.widget<ElevatedButton>(shipButton()).onPressed, isNull);
    });
  });

  group('BarterMouPage', () {
    testWidgets('must be agreed before it can be confirmed', (tester) async {
      bool? result;
      await _pump(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => const BarterMouPage(
                        offerId: 5,
                        offeredProductName: 'Jaket Saya',
                        requestedProductName: 'Sepatu Target',
                      ),
                    ),
                  );
                },
                child: const Text('Buka MoU'),
              ),
            ),
          ),
        ),
      );

      await _tap(tester, 'Buka MoU');
      expect(find.text('#5'), findsOneWidget);
      expect(find.text('-'), findsOneWidget);
      final confirm = find.widgetWithText(
        ElevatedButton,
        'Simpan & Konfirmasi Persetujuan',
      );
      await tester.ensureVisible(confirm);
      expect(tester.widget<ElevatedButton>(confirm).onPressed, isNull);

      await _tap(tester, 'SAYA SETUJU DENGAN MOU INI');
      await tester.tap(confirm);
      await tester.pumpAndSettle();

      expect(result, isTrue);
    });

    testWidgets('formats the offer date and keeps prior agreement', (
      tester,
    ) async {
      final date = DateTime(2026, 3, 7, 12);
      await _pump(
        tester,
        BarterMouPage(
          offerId: 5,
          offeredProductName: 'Jaket Saya',
          requestedProductName: 'Sepatu Target',
          createdAt: date.toUtc().toIso8601String(),
          initialAgreed: true,
        ),
      );

      expect(find.text('07/03/2026'), findsOneWidget);
      expect(
        find.text(
          'Anda telah menyetujui ketentuan MoU untuk penawaran barter ini.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('shows an unparseable date as is', (tester) async {
      await _pump(
        tester,
        const BarterMouPage(
          offerId: 5,
          offeredProductName: 'A',
          requestedProductName: 'B',
          createdAt: 'kemarin',
        ),
      );

      expect(find.text('kemarin'), findsOneWidget);
    });
  });

  group('TransactionDetailPage', () {
    testWidgets('shows the transaction and links to its offer', (tester) async {
      await _pump(tester, TransactionDetailPage(api: api, transactionId: 9));

      expect(find.text('Transaksi #9'), findsOneWidget);
      expect(find.text('#5'), findsOneWidget);

      await _tap(tester, 'Lihat Detail Penawaran #5');
      expect(find.byType(OfferDetailPage), findsOneWidget);
    });
  });
}
