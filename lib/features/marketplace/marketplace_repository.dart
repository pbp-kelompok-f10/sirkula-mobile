import 'package:http/http.dart' as http;
import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/features/marketplace/marketplace_models.dart';

class MarketplaceRepository {
  const MarketplaceRepository(this.api);

  final ApiClient api;

  Future<List<MarketplaceProduct>> fetchCatalog(
    MarketplaceFilter filter,
  ) async {
    final params = filter.toQueryParameters();
    final suffix = params.isEmpty
        ? ''
        : '?${Uri(queryParameters: params).query}';
    final data = await api.get('marketplace/products/$suffix');
    return _extractList(data)
        .whereType<Map>()
        .map((e) => MarketplaceProduct.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<MarketplaceProduct> fetchProductDetail(int id) async {
    final data = await api.get('marketplace/products/$id/');
    return MarketplaceProduct.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<List<MarketplaceProduct>> fetchMyProducts() async {
    final data = await api.get('marketplace/my/products/');
    return _extractList(data)
        .whereType<Map>()
        .map((e) => MarketplaceProduct.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<MarketplaceProduct> saveProduct({
    int? id,
    required String listingType,
    required String name,
    required String brand,
    required String size,
    required String price,
    required String description,
    required String usageDuration,
    required String barterReason,
    required String barterWanted,
    required String location,
    required bool isAvailable,
    List<int>? imageBytes,
    String? imageFilename,
  }) async {
    final fields = <String, String>{
      'listing_type': listingType,
      'name': name.trim(),
      'brand': brand.trim(),
      'size': size.trim(),
      'price': price.trim().isEmpty ? '0' : price.trim(),
      'description': description.trim(),
      'usage_duration': usageDuration.trim(),
      'barter_reason': barterReason.trim(),
      'barter_wanted': barterWanted.trim(),
      'location': location.trim(),
      'is_available': isAvailable ? 'true' : 'false',
    };
    final path = id == null
        ? 'marketplace/my/products/'
        : 'marketplace/my/products/$id/';
    final method = id == null ? 'POST' : 'PATCH';
    final dynamic data;
    if (imageBytes != null && imageBytes.isNotEmpty) {
      data = await api.sendMultipart(
        method,
        path,
        fields: fields,
        files: [
          http.MultipartFile.fromBytes(
            'image',
            imageBytes,
            filename: imageFilename ?? 'product.jpg',
          ),
        ],
      );
    } else if (id == null) {
      data = await api.post(path, {...fields, 'is_available': isAvailable});
    } else {
      data = await api.patch(path, {...fields, 'is_available': isAvailable});
    }
    return MarketplaceProduct.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<MarketplaceProduct> toggleAvailability(
    int id,
    bool isAvailable,
  ) async {
    final data = await api.patch('marketplace/my/products/$id/', {
      'is_available': isAvailable,
    });
    return MarketplaceProduct.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> deleteProduct(int id) async {
    await api.delete('marketplace/my/products/$id/');
  }

  Future<ProductGalleryImage> uploadGalleryImage({
    required int productId,
    required List<int> bytes,
    required String filename,
    int order = 0,
  }) async {
    final data = await api.sendMultipart(
      'POST',
      'marketplace/my/products/$productId/images/',
      fields: {'order': '$order'},
      files: [http.MultipartFile.fromBytes('image', bytes, filename: filename)],
    );
    return ProductGalleryImage.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> deleteGalleryImage(int productId, int imageId) async {
    await api.delete('marketplace/my/products/$productId/images/$imageId/');
  }

  Future<CartSummary> fetchCart() async {
    final data = await api.get('transactions/cart/');
    if (data is Map) {
      return CartSummary.fromJson(Map<String, dynamic>.from(data));
    }
    return const CartSummary(items: [], total: 0);
  }

  Future<void> addToCart(int productId) async {
    await api.post('transactions/cart/items/$productId/', {});
  }

  Future<void> removeFromCart(int productId) async {
    await api.delete('transactions/cart/items/$productId/');
  }

  Future<void> clearCart() async {
    await api.delete('transactions/cart/');
  }

  Future<Map<String, dynamic>> checkout({
    required String address,
    required String phoneNumber,
    required String purchaseMethod,
    required String shippingMethod,
  }) async {
    final data = await api.post('transactions/checkout/', {
      'address': address.trim(),
      'phone_number': phoneNumber.trim(),
      'purchase_method': purchaseMethod,
      'shipping_method': shippingMethod,
    });
    return data is Map
        ? Map<String, dynamic>.from(data)
        : const <String, dynamic>{};
  }

  Future<List<BarterOfferSummary>> fetchOutgoingBarterOffers() async {
    final data = await api.get('bartering/offers/?direction=outgoing');
    return _extractList(data)
        .whereType<Map>()
        .map((e) => BarterOfferSummary.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> createBarterOffer({
    required int requestedProductId,
    required int offeredProductId,
    String message = '',
  }) async {
    await api.post('bartering/offers/', {
      'requested_product': requestedProductId,
      'offered_product': offeredProductId,
      'message': message.trim(),
    });
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is List) return data;
    if (data is Map && data['results'] is List) {
      return data['results'] as List;
    }
    return const [];
  }
}
