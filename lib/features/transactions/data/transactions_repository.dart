import 'package:sirkula_mobile/core/api_client.dart';

/// Satu baris di Keranjang: barang thrift yang akan dibeli, atau barang
/// yang sedang diajukan untuk barter.
class CartEntry {
  const CartEntry.thrift({required this.product})
    : offerId = null,
      offeredProduct = null;

  const CartEntry.barter({
    required this.product,
    required int this.offerId,
    required this.offeredProduct,
  });

  /// Data produk dari `GET marketplace/products/<id>/`.
  final Map<String, dynamic> product;

  /// Id tawaran barter; null untuk barang thrift.
  final int? offerId;

  /// Barang milik pengguna yang ditawarkan sebagai gantinya.
  final Map<String, dynamic>? offeredProduct;

  bool get isBarter => offerId != null;

  /// Kunci unik di satu keranjang (id produk bisa muncul di dua jenis).
  String get key => isBarter ? 'barter-$offerId' : 'thrift-${product['id']}';

  dynamic get sellerId => product['seller'];

  num get price => num.tryParse('${product['price'] ?? ''}') ?? 0;
}

/// Isi formulir checkout, sesuai `CheckoutSerializer` di backend.
class CheckoutForm {
  const CheckoutForm({
    required this.address,
    required this.phoneNumber,
    required this.purchaseMethod,
    required this.shippingMethod,
  });

  final String address;
  final String phoneNumber;

  /// `COD` atau `PICKUP`.
  final String purchaseMethod;

  /// `FAST`, `REGULAR`, atau `ECONOMY`.
  final String shippingMethod;

  Map<String, dynamic> toJson() => {
    'address': address,
    'phone_number': phoneNumber,
    'purchase_method': purchaseMethod,
    'shipping_method': shippingMethod,
  };
}

/// Ongkir per metode pengiriman, sama dengan `SHIPPING_COSTS` di backend.
const shippingCosts = {'FAST': 10000, 'REGULAR': 2500, 'ECONOMY': 0};

/// Label metode pembelian, sama dengan `Order.PurchaseMethod` di backend.
const purchaseMethodLabels = {
  'COD': 'Cash on Delivery',
  'PICKUP': 'Ambil Sendiri',
};

/// Label metode pengiriman.
const shippingMethodLabels = {
  'FAST': 'Cepat',
  'REGULAR': 'Reguler',
  'ECONOMY': 'Ekonomi',
};

/// Biaya admin per pesanan, sama dengan backend.
const adminFee = 1000;

/// Semua akses API modul Transaksi dikumpulkan di sini, supaya halaman
/// cukup mengurus tampilan.
class TransactionsRepository {
  TransactionsRepository(this.api);

  final ApiClient api;
  final _products = <String, Map<String, dynamic>>{};

  /// Detail produk, disimpan sementara supaya tidak diambil berulang.
  Future<Map<String, dynamic>> product(dynamic id) async {
    final key = '$id';
    final cached = _products[key];
    if (cached != null) return cached;
    try {
      final data = await api.get('marketplace/products/$id/');
      return _products[key] = Map<String, dynamic>.from(data as Map);
    } on ApiException {
      // Produk yang sudah dihapus tetap ditampilkan seadanya.
      return {'id': id, 'name': 'Produk #$id'};
    }
  }

  /// Barang thrift di keranjang dan ajuan barter yang masih menunggu.
  Future<List<CartEntry>> fetchCart() async {
    final results = await Future.wait([
      api.get('transactions/cart/'),
      api.get('bartering/offers/?direction=outgoing'),
    ]);
    final cart = results[0] is Map ? results[0] as Map : const {};
    final offers = _list(results[1])
        .where((offer) => offer['status'] == 'PENDING')
        .toList();

    final thrift = await Future.wait([
      for (final item in _list(cart['items']))
        product(item['id'])
            .then((data) => CartEntry.thrift(product: {...item, ...data})),
    ]);
    final barter = await Future.wait([
      for (final offer in offers)
        Future.wait([
          product(offer['requested_product']),
          product(offer['offered_product']),
        ]).then(
          (data) => CartEntry.barter(
            product: data[0],
            offerId: offer['id'] as int,
            offeredProduct: data[1],
          ),
        ),
    ]);
    return [...thrift, ...barter];
  }

  Future<void> addToCart(dynamic productId) =>
      api.post('transactions/cart/items/$productId/', {});

  /// Mengeluarkan barang thrift dari keranjang, atau membatalkan ajuan
  /// barter.
  Future<void> remove(CartEntry entry) async {
    if (entry.isBarter) {
      await api.post('bartering/offers/${entry.offerId}/cancel/', {});
    } else {
      await api.delete('transactions/cart/items/${entry.product['id']}/');
    }
  }

  /// Checkout barang thrift yang dipilih saja.
  ///
  /// Backend selalu memproses seluruh isi keranjang, jadi barang yang tidak
  /// dipilih dikeluarkan sebentar lalu dimasukkan kembali setelah checkout,
  /// baik berhasil maupun gagal.
  Future<Map<String, dynamic>> checkout({
    required List<CartEntry> selected,
    required List<CartEntry> cart,
    required CheckoutForm form,
  }) async {
    final ids = {for (final entry in selected) '${entry.product['id']}'};
    final parked = [
      for (final entry in cart)
        if (!entry.isBarter && !ids.contains('${entry.product['id']}')) entry,
    ];
    for (final entry in parked) {
      await remove(entry);
    }
    try {
      final order = await api.post('transactions/checkout/', form.toJson());
      return Map<String, dynamic>.from(order as Map);
    } finally {
      for (final entry in parked) {
        try {
          await addToCart(entry.product['id']);
        } on ApiException {
          // Barang yang sudah tidak tersedia memang tidak bisa dikembalikan.
        }
      }
    }
  }

  /// Pesanan sebagai pembeli (`buyer`) atau penjual (`seller`).
  Future<List<Map<String, dynamic>>> fetchOrders({required String role}) async {
    return _list(await api.get('transactions/orders/?role=$role'));
  }

  Future<Map<String, dynamic>> fetchOrder(dynamic id) async {
    return Map<String, dynamic>.from(
      await api.get('transactions/orders/$id/') as Map,
    );
  }

  Future<Map<String, dynamic>> updateStatus(dynamic id, String status) async {
    return Map<String, dynamic>.from(
      await api.post('transactions/orders/$id/status/', {'status': status})
          as Map,
    );
  }

  Future<Map<String, dynamic>> checkPayment(dynamic id) async {
    return Map<String, dynamic>.from(
      await api.post('transactions/orders/$id/payment-status/', {}) as Map,
    );
  }

  List<Map<String, dynamic>> _list(dynamic data) {
    final items = data is Map ? data['results'] : data;
    if (items is! List) return [];
    return [for (final item in items) Map<String, dynamic>.from(item as Map)];
  }
}

/// Label status pesanan, sama dengan `Order.Status` di backend.
const orderStatusLabels = {
  'PENDING': 'Menunggu konfirmasi',
  'CONFIRMED': 'Dikonfirmasi',
  'SHIPPED': 'Dikirim',
  'COMPLETED': 'Selesai',
  'CANCELLED': 'Dibatalkan',
};

/// Status berikutnya yang boleh dipilih penjual, sama dengan backend.
const orderTransitions = {
  'PENDING': ['CONFIRMED', 'CANCELLED'],
  'CONFIRMED': ['SHIPPED', 'CANCELLED'],
  'SHIPPED': ['COMPLETED'],
};

const paymentStatusLabels = {
  'PENDING': 'Menunggu pembayaran',
  'PAID': 'Lunas',
  'FAILED': 'Gagal',
};

String orderStatusLabel(dynamic status) =>
    orderStatusLabels['$status'] ?? '$status';

String paymentStatusLabel(dynamic status) =>
    paymentStatusLabels['$status'] ?? '$status';

/// "2026-12-08T10:15:00Z" → "08 Des 2026".
String formatDate(dynamic value) {
  final date = DateTime.tryParse('$value')?.toLocal();
  if (date == null) return '';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${date.day.toString().padLeft(2, '0')} '
      '${months[date.month - 1]} ${date.year}';
}
