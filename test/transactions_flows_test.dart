import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/core/components/components.dart';
import 'package:sirkula_mobile/features/transactions/cart_page.dart';
import 'package:sirkula_mobile/features/transactions/data/transactions_repository.dart';
import 'package:sirkula_mobile/features/transactions/order_detail_page.dart';
import 'package:sirkula_mobile/features/transactions/payment_page.dart';
import 'package:sirkula_mobile/features/transactions/transactions_page.dart';

import 'transactions_test.dart';

/// Versi [FakeTransactionsApi] yang bisa logout, gagal, dan membalas
/// pengecekan pembayaran.
class FlowApi extends FakeTransactionsApi {
  bool loggedIn = true;
  bool failOrders = false;
  ApiException? paymentError;

  /// Backend melunasi pesanan yang masih menunggu.
  String paymentStatus = 'PAID';

  @override
  bool get isAuthenticated => loggedIn;

  void setLoggedIn(bool value) {
    loggedIn = value;
    notifyListeners();
  }

  @override
  Future<dynamic> get(String path) async {
    if (failOrders && path.startsWith('transactions/orders/')) {
      calls.add('GET $path');
      throw const ApiException('Server mati');
    }
    return super.get(path);
  }

  @override
  Future<dynamic> post(String path, Map<String, dynamic> data) async {
    if (path == 'transactions/orders/7/payment-status/') {
      calls.add('POST $path');
      if (paymentError != null) throw paymentError!;
      order = {...order, 'payment_status': paymentStatus};
      return order;
    }
    return super.post(path, data);
  }
}

Future<void> _pump(WidgetTester tester, Widget page) async {
  await tester.binding.setSurfaceSize(const Size(420, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(MaterialApp(theme: SirkulaTheme.light, home: page));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  late FlowApi api;

  setUp(() {
    api = FlowApi();
    addTearDown(api.dispose);
  });

  group('TransactionsPage', () {
    testWidgets('guests are asked to log in and nothing is requested', (
      tester,
    ) async {
      api.loggedIn = false;
      await _pump(tester, Scaffold(body: TransactionsPage(api: api)));

      expect(find.textContaining('Masuk dulu'), findsOneWidget);
      expect(api.calls, isEmpty);
    });

    testWidgets('loads orders after logging in and clears them on logout', (
      tester,
    ) async {
      api.loggedIn = false;
      await _pump(tester, Scaffold(body: TransactionsPage(api: api)));

      api.setLoggedIn(true);
      await tester.pumpAndSettle();
      expect(find.text('ORD-ABC'), findsOneWidget);

      api.setLoggedIn(false);
      await tester.pumpAndSettle();
      expect(find.text('ORD-ABC'), findsNothing);
      expect(find.textContaining('Masuk dulu'), findsOneWidget);
    });

    testWidgets('shows an error and recovers when retried', (tester) async {
      api.failOrders = true;
      await _pump(tester, Scaffold(body: TransactionsPage(api: api)));
      expect(find.textContaining('tidak dapat dimuat'), findsOneWidget);

      api.failOrders = false;
      await _tap(tester, find.text('Coba lagi'));
      expect(find.text('ORD-ABC'), findsOneWidget);
    });

    testWidgets('shows a different empty message for buyers and sellers', (
      tester,
    ) async {
      api.order = {...api.order, 'status': 'CANCELLED'};
      await _pump(tester, Scaffold(body: TransactionsPage(api: api)));

      // Filter status yang tidak cocok mengosongkan daftar.
      await _tap(tester, find.text('Selesai'));
      expect(find.text('Belum ada pembelian.'), findsOneWidget);

      await _tap(tester, find.text('Penjualan'));
      expect(find.text('Belum ada barangmu yang terjual.'), findsOneWidget);
    });

    testWidgets('opens the cart and reloads the orders when coming back', (
      tester,
    ) async {
      await _pump(tester, Scaffold(body: TransactionsPage(api: api)));
      final loadsBefore = api.calls
          .where((c) => c == 'GET transactions/orders/?role=buyer')
          .length;

      await _tap(tester, find.text('Keranjang'));
      expect(find.byType(CartPage), findsOneWidget);

      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      final loadsAfter = api.calls
          .where((c) => c == 'GET transactions/orders/?role=buyer')
          .length;
      expect(loadsAfter, loadsBefore + 1);
    });

    testWidgets('opens an order as buyer and as seller', (tester) async {
      await _pump(tester, Scaffold(body: TransactionsPage(api: api)));

      await _tap(tester, find.text('ORD-ABC'));
      expect(find.byType(OrderDetailPage), findsOneWidget);
      expect(find.text('Konfirmasi'), findsNothing);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();

      await _tap(tester, find.text('Penjualan'));
      await _tap(tester, find.text('ORD-ABC'));
      expect(find.text('Konfirmasi'), findsOneWidget);
    });
  });

  group('PaymentPage', () {
    Future<void> pumpPayment(WidgetTester tester) => _pump(
      tester,
      PaymentPage(repository: TransactionsRepository(api), order: api.order),
    );

    String payCall() => 'POST transactions/orders/7/payment-status/';

    testWidgets('settles a pending order automatically once', (tester) async {
      await pumpPayment(tester);

      expect(api.calls.where((c) => c == payCall()), hasLength(1));
      expect(find.text('Pembayaran berhasil!'), findsOneWidget);
      expect(find.text('Status: Lunas'), findsOneWidget);
      expect(find.text('Coba lagi'), findsNothing);
      expect(find.text('Cek status pembayaran'), findsNothing);
    });

    testWidgets('a paid order is shown without another request', (
      tester,
    ) async {
      api.order = {...api.order, 'payment_status': 'PAID'};
      await pumpPayment(tester);

      expect(api.calls, isNot(contains(payCall())));
      expect(find.text('Pembayaran berhasil!'), findsOneWidget);
    });

    testWidgets('a failed order is shown as failed', (tester) async {
      api.paymentStatus = 'FAILED';
      await pumpPayment(tester);

      expect(find.text('Pembayaran gagal'), findsOneWidget);
      expect(find.text('Status: Gagal'), findsOneWidget);
    });

    testWidgets('an error can be retried', (tester) async {
      api.paymentError = const ApiException('Server sibuk.');
      await pumpPayment(tester);

      expect(find.text('Server sibuk.'), findsOneWidget);
      expect(find.text('Pembayaran belum selesai'), findsOneWidget);

      api.paymentError = null;
      await _tap(tester, find.text('Coba lagi'));

      expect(find.text('Pembayaran berhasil!'), findsOneWidget);
      expect(find.text('Server sibuk.'), findsNothing);
      expect(api.calls.where((c) => c == payCall()), hasLength(2));
    });

    testWidgets('opens the order detail in place of the payment page', (
      tester,
    ) async {
      await pumpPayment(tester);

      await _tap(tester, find.text('Lihat detail pesanan'));

      expect(find.byType(OrderDetailPage), findsOneWidget);
      expect(find.byType(PaymentPage), findsNothing);
    });

    testWidgets('going back returns true so the caller can refresh', (
      tester,
    ) async {
      bool? result;
      await _pump(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => PaymentPage(
                      repository: TransactionsRepository(api),
                      order: api.order,
                    ),
                  ),
                );
              },
              child: const Text('Bayar'),
            ),
          ),
        ),
      );

      await _tap(tester, find.text('Bayar'));
      expect(find.byType(PaymentPage), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(PaymentPage), findsNothing);
      expect(result, isTrue);
    });
  });

  testWidgets('a buyer finishes paying an old pending order', (tester) async {
    await _pump(
      tester,
      OrderDetailPage(repository: TransactionsRepository(api), orderId: 7),
    );

    await _tap(tester, find.text('Selesaikan pembayaran'));

    expect(find.byType(PaymentPage), findsOneWidget);
    expect(find.text('Pembayaran berhasil!'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    // Detail dimuat ulang dan tombol pembayaran hilang.
    expect(find.text('Selesaikan pembayaran'), findsNothing);
    expect(find.text('Lunas'), findsWidgets);
  });
}
