import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/core/components/components.dart';
import 'package:sirkula_mobile/features/transactions/cart_page.dart';
import 'package:sirkula_mobile/features/transactions/data/transactions_repository.dart';
import 'package:sirkula_mobile/features/transactions/order_detail_page.dart';
import 'package:sirkula_mobile/features/transactions/transactions_page.dart';
import 'package:sirkula_mobile/features/transactions/widgets/add_to_cart_button.dart';

/// API palsu dengan keranjang berisi 2 barang thrift dan 1 ajuan barter.
class FakeTransactionsApi extends ApiClient {
  final calls = <String>[];
  final cart = <int>[1, 2];
  final offers = <Map<String, dynamic>>[
    {
      'id': 9,
      'status': 'PENDING',
      'requested_product': 3,
      'offered_product': 4,
    },
  ];
  Map<String, dynamic> order = {
    'id': 7,
    'order_number': 'ORD-ABC',
    'status': 'PENDING',
    'payment_status': 'PENDING',
    'total': '53500',
    'subtotal': '50000',
    'shipping_cost': '2500',
    'admin_fee': '1000',
    'created_at': '2026-12-08T10:00:00Z',
    'items': [
      {'id': 1, 'product': 1, 'price': '50000'},
    ],
    'status_history': [
      {'status': 'PENDING', 'note': 'Pesanan dibuat.'},
    ],
  };

  static const products = {
    1: {'id': 1, 'name': 'Kemeja Flanel', 'price': '50000', 'seller': 10},
    2: {'id': 2, 'name': 'Celana Jeans', 'price': '80000', 'seller': 10},
    3: {'id': 3, 'name': 'Tracksuit Jacket', 'seller': 11},
    4: {'id': 4, 'name': 'Kaos Hitam', 'seller': 12},
  };

  @override
  bool get isAuthenticated => true;

  @override
  Future<dynamic> get(String path) async {
    calls.add('GET $path');
    if (path == 'transactions/cart/') {
      return {
        'items': [for (final id in cart) products[id]],
        'total': '0',
      };
    }
    if (path.startsWith('bartering/offers/')) return offers;
    if (path.startsWith('transactions/orders/7/')) return order;
    if (path.startsWith('transactions/orders/')) return [order];
    final id = int.parse(
      RegExp(r'products/(\d+)/').firstMatch(path)!.group(1)!,
    );
    return products[id];
  }

  @override
  Future<dynamic> post(String path, Map<String, dynamic> data) async {
    calls.add('POST $path');
    final add = RegExp(r'cart/items/(\d+)/').firstMatch(path);
    if (add != null) cart.add(int.parse(add.group(1)!));
    if (path.endsWith('/cancel/')) offers.clear();
    if (path == 'transactions/checkout/') {
      cart.clear();
      return order;
    }
    if (path.endsWith('/status/')) {
      order = {...order, 'status': data['status']};
      return order;
    }
    return null;
  }

  @override
  Future<dynamic> delete(String path) async {
    calls.add('DELETE $path');
    final id = RegExp(r'cart/items/(\d+)/').firstMatch(path)!.group(1)!;
    cart.remove(int.parse(id));
    return null;
  }
}

Future<void> _pump(WidgetTester tester, Widget page) async {
  await tester.binding.setSurfaceSize(const Size(420, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(MaterialApp(theme: SirkulaTheme.light, home: page));
  await tester.pumpAndSettle();
}

void main() {
  test('ApiClient keeps the Django session cookie for the cart', () async {
    final cookies = <String?>[];
    final api = ApiClient(
      client: MockClient((request) async {
        cookies.add(request.headers['Cookie']);
        return http.Response(
          jsonEncode({'items': []}),
          200,
          headers: {'set-cookie': 'sessionid=abc123; Path=/; HttpOnly'},
        );
      }),
    );
    addTearDown(api.dispose);

    await api.get('transactions/cart/');
    await api.delete('transactions/cart/items/1/');
    expect(cookies, [null, 'sessionid=abc123']);
  });

  test('checkout keeps unselected thrift items in the cart', () async {
    final api = FakeTransactionsApi();
    addTearDown(api.dispose);
    final repository = TransactionsRepository(api);
    final cart = await repository.fetchCart();

    await repository.checkout(
      selected: [cart.first],
      cart: cart,
      form: const CheckoutForm(
        address: 'Jl. Margonda Raya 1, Depok',
        phoneNumber: '081234567890',
        purchaseMethod: 'COD',
        shippingMethod: 'REGULAR',
      ),
    );

    expect(
      api.calls,
      containsAllInOrder([
        'DELETE transactions/cart/items/2/',
        'POST transactions/checkout/',
        'POST transactions/cart/items/2/',
      ]),
    );
    expect(api.cart, [2]);
  });

  testWidgets('cart groups items, filters tabs and totals selected thrift', (
    tester,
  ) async {
    final api = FakeTransactionsApi();
    addTearDown(api.dispose);
    await _pump(tester, CartPage(api: api));

    expect(find.text('Keranjang (3)'), findsOneWidget);
    expect(find.text('Tukar Dengan: Kaos Hitam'), findsOneWidget);
    expect(find.text('Penjual #10'), findsOneWidget);
    // Semua barang thrift langsung dipilih.
    expect(find.text('Rp 130.000'), findsOneWidget);
    expect(find.text('Checkout (2)'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Pilih Celana Jeans'));
    await tester.pump();
    expect(find.text('Rp 50.000'), findsWidgets);
    expect(find.text('Checkout (1)'), findsOneWidget);

    await tester.tap(find.text('Ajuan Barter'));
    await tester.pump();
    expect(find.text('Kemeja Flanel'), findsNothing);
    expect(find.text('Tracksuit Jacket'), findsOneWidget);
    expect(
      find.text('Ajuan barter diproses terpisah dari pembelian thrift.'),
      findsOneWidget,
    );
  });

  testWidgets('removing a cart item asks first, then calls the API', (
    tester,
  ) async {
    final api = FakeTransactionsApi();
    addTearDown(api.dispose);
    await _pump(tester, CartPage(api: api));

    await tester.tap(find.bySemanticsLabel('Hapus Kemeja Flanel'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(api.calls, contains('DELETE transactions/cart/items/1/'));
    expect(find.text('Kemeja Flanel'), findsNothing);
    expect(find.text('Keranjang (2)'), findsOneWidget);
  });

  testWidgets('checkout validates the form before sending', (tester) async {
    final api = FakeTransactionsApi();
    addTearDown(api.dispose);
    await _pump(tester, CartPage(api: api));

    await tester.tap(find.text('Checkout (2)'));
    await tester.pumpAndSettle();
    expect(find.text('Barang (2)'), findsOneWidget);
    // 130.000 + ongkir reguler 2.500 + admin 1.000.
    expect(find.text('Bayar Rp 133.500'), findsOneWidget);

    await tester.tap(find.text('Bayar Rp 133.500'));
    await tester.pump();
    expect(find.textContaining('Tulis alamat lengkap'), findsOneWidget);
    expect(api.calls, isNot(contains('POST transactions/checkout/')));

    await tester.enterText(
      find.byType(TextField).first,
      'Jl. Margonda Raya 1, Depok',
    );
    await tester.enterText(find.byType(TextField).last, '081234567890');
    await tester.tap(find.text('Bayar Rp 133.500'));
    await tester.pumpAndSettle();

    expect(api.calls, contains('POST transactions/checkout/'));
    expect(find.text('Scan QRIS untuk membayar'), findsOneWidget);
    expect(find.text('ORD-ABC'), findsOneWidget);
  });

  testWidgets('transactions page lists orders for buyer and seller', (
    tester,
  ) async {
    final api = FakeTransactionsApi();
    addTearDown(api.dispose);
    await _pump(tester, Scaffold(body: TransactionsPage(api: api)));

    expect(find.text('ORD-ABC'), findsOneWidget);
    expect(find.text('Menunggu konfirmasi'), findsOneWidget);
    expect(api.calls, contains('GET transactions/orders/?role=buyer'));

    await tester.tap(find.text('Penjualan'));
    await tester.pumpAndSettle();
    expect(api.calls, contains('GET transactions/orders/?role=seller'));

    await tester.ensureVisible(find.text('Selesai'));
    await tester.tap(find.text('Selesai'));
    await tester.pump();
    expect(find.text('ORD-ABC'), findsNothing);
  });

  testWidgets('seller can move an order to the next status', (tester) async {
    final api = FakeTransactionsApi();
    addTearDown(api.dispose);
    await _pump(
      tester,
      OrderDetailPage(
        repository: TransactionsRepository(api),
        orderId: 7,
        asSeller: true,
      ),
    );

    expect(find.text('Kemeja Flanel'), findsOneWidget);
    await tester.tap(find.text('Konfirmasi'));
    await tester.pumpAndSettle();

    expect(api.calls, contains('POST transactions/orders/7/status/'));
    expect(find.text('Dikonfirmasi'), findsOneWidget);
    expect(find.text('Tandai dikirim'), findsOneWidget);
  });

  testWidgets('add to cart button stays small and confirms the add', (
    tester,
  ) async {
    final api = FakeTransactionsApi();
    addTearDown(api.dispose);
    await _pump(
      tester,
      Scaffold(
        bottomNavigationBar: AddToCartButton(
          api: api,
          product: const {'id': 3, 'listing_type': 'THRIFT'},
        ),
      ),
    );

    // Dulu tombol ini memenuhi seluruh layar.
    expect(tester.getSize(find.byType(AddToCartButton)).height, lessThan(120));
    await tester.tap(find.text('Tambah ke Keranjang'));
    await tester.pump();
    expect(api.calls, contains('POST transactions/cart/items/3/'));
    expect(find.text('Barang masuk ke keranjang.'), findsOneWidget);
    // Snackbar hilang sendiri.
    // Animasi masuk selesai dulu, baru hitungan 4 detik snackbar dimulai.
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Barang masuk ke keranjang.'), findsNothing);
  });
}
