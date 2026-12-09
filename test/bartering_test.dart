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

  @override
  bool get isAuthenticated => authenticated;

  Map<String, dynamic> get _offer => {
    'id': 5,
    'status': offerStatus,
    'offered_product': 1,
    'requested_product': 2,
    'message': 'Tukar ya',
    'created_at': '2026-11-01T08:00:00Z',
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
      case 'bartering/transactions/':
        return transactions;
      case 'bartering/offers/5/':
        return _offer;
      case 'bartering/transactions/9/':
        return transactions.first;
      case 'marketplace/products/1/':
        return {'id': 1, 'name': 'Jaket Saya', 'price': null};
      case 'marketplace/products/2/':
        return {'id': 2, 'name': 'Sepatu Target', 'price': null};
      case 'marketplace/my/products/':
        return [
          {'id': 1, 'name': 'Jaket Saya'},
        ];
      case 'marketplace/products/':
        return [
          {'id': 1, 'name': 'Jaket Saya'},
          {'id': 2, 'name': 'Sepatu Target'},
        ];
    }
    throw ApiException('Tidak diharapkan: $path');
  }

  @override
  Future<dynamic> post(String path, Map<String, dynamic> data) async {
    posts[path] = data;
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
      expect(api.gets, contains('marketplace/products/'));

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
  });

  group('OfferDetailPage', () {
    testWidgets('pending offers show the offered and requested products', (
      tester,
    ) async {
      await _pump(tester, OfferDetailPage(api: api, offerId: 5));

      expect(find.text('Penawaran Barter #5'), findsOneWidget);
      expect(find.text('Jaket Saya'), findsOneWidget);
      expect(find.text('Sepatu Target'), findsOneWidget);
    });

    for (final (label, action) in [
      ('Terima', 'accept'),
      ('Tolak', 'reject'),
      ('Batalkan', 'cancel'),
    ]) {
      testWidgets('pending offers can be handled with "$label"', (
        tester,
      ) async {
        await _pump(tester, OfferDetailPage(api: api, offerId: 5));

        await _tap(tester, label);

        expect(api.posts.keys, ['bartering/offers/5/$action/']);
      });
    }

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

    testWidgets('an empty tracking number is not submitted', (tester) async {
      api.offerStatus = 'ACCEPTED';
      await _pump(tester, OfferDetailPage(api: api, offerId: 5));

      await _tap(tester, 'Konfirmasi Pengiriman (Input Resi)');
      await _tap(tester, 'Kirim Resi');

      expect(api.posts, isEmpty);
    });

    testWidgets('shipping offers can be confirmed as received', (tester) async {
      api.offerStatus = 'SHIPPING';
      await _pump(tester, OfferDetailPage(api: api, offerId: 5));

      await _tap(tester, 'Konfirmasi Barang Diterima');
      expect(api.posts.keys, contains('bartering/offers/5/received/'));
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
