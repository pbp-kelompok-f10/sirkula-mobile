import 'package:flutter/material.dart';

class MarketplacePalette {
  static const background = Color(0xFFFEFEF9);
  static const primary = Color(0xFF194D36);
  static const heading = Color(0xFF213B2D);
  static const muted = Color(0xFF526658);
  static const border = Color(0xFFD7E1D3);
  static const softMint = Color(0xFFEAF2DF);
  static const lime = Color(0xFFE1EF86);
  static const searchFill = Color(0xFFEAEBED);
  static const bannerBg = Color(0xFFE9F0DF);
}

class ProductGalleryImage {
  const ProductGalleryImage({
    required this.id,
    required this.image,
    required this.order,
  });

  final int id;
  final String image;
  final int order;

  factory ProductGalleryImage.fromJson(Map<String, dynamic> json) {
    return ProductGalleryImage(
      id: _toInt(json['id']),
      image: (json['image'] ?? '').toString(),
      order: _toInt(json['order']),
    );
  }
}

class MarketplaceProduct {
  const MarketplaceProduct({
    required this.id,
    required this.sellerId,
    required this.sellerUsername,
    required this.listingType,
    required this.name,
    required this.brand,
    required this.size,
    required this.price,
    required this.image,
    required this.description,
    required this.usageDuration,
    required this.barterReason,
    required this.barterWanted,
    required this.barterWantedList,
    required this.location,
    required this.isAvailable,
    required this.gallery,
  });

  final int id;
  final int sellerId;
  final String sellerUsername;
  final String listingType;
  final String name;
  final String brand;
  final String size;
  final double price;
  final String image;
  final String description;
  final String usageDuration;
  final String barterReason;
  final String barterWanted;
  final List<String> barterWantedList;
  final String location;
  final bool isAvailable;
  final List<ProductGalleryImage> gallery;

  bool get isBarter => listingType.toUpperCase() == 'BARTER';
  String get listingTypeLabel => isBarter ? 'Barter' : 'Thrift';

  factory MarketplaceProduct.fromJson(Map<String, dynamic> json) {
    final rawGallery = json['gallery'] is List
        ? json['gallery'] as List
        : const [];
    final rawWanted = json['barter_wanted_list'] is List
        ? (json['barter_wanted_list'] as List)
              .map((e) => e.toString())
              .where((e) => e.trim().isNotEmpty)
              .toList()
        : (json['barter_wanted'] ?? '')
              .toString()
              .split('\n')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();
    return MarketplaceProduct(
      id: _toInt(json['id']),
      sellerId: _toInt(json['seller']),
      sellerUsername: (json['seller_username'] ?? 'Penjual').toString(),
      listingType: (json['listing_type'] ?? 'THRIFT').toString().toUpperCase(),
      name: (json['name'] ?? '').toString(),
      brand: (json['brand'] ?? '').toString(),
      size: (json['size'] ?? '').toString(),
      price: _toDouble(json['price']),
      image: (json['image'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      usageDuration: (json['usage_duration'] ?? '').toString(),
      barterReason: (json['barter_reason'] ?? '').toString(),
      barterWanted: (json['barter_wanted'] ?? '').toString(),
      barterWantedList: rawWanted,
      location: (json['location'] ?? '').toString(),
      isAvailable: json['is_available'] != false,
      gallery: rawGallery
          .whereType<Map>()
          .map(
            (e) => ProductGalleryImage.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
    );
  }
}

class MarketplaceFilter {
  const MarketplaceFilter({
    this.query = '',
    this.listingType,
    this.minPrice = '',
    this.maxPrice = '',
    this.size = '',
    this.location = '',
    this.sort = 'newest',
  });

  final String query;
  final String? listingType;
  final String minPrice;
  final String maxPrice;
  final String size;
  final String location;
  final String sort;

  int get activeFilterCount {
    var count = 0;
    if (minPrice.trim().isNotEmpty) count++;
    if (maxPrice.trim().isNotEmpty) count++;
    if (size.trim().isNotEmpty) count++;
    if (location.trim().isNotEmpty) count++;
    return count;
  }

  MarketplaceFilter copyWith({
    String? query,
    String? listingType,
    bool clearListingType = false,
    String? minPrice,
    String? maxPrice,
    String? size,
    String? location,
    String? sort,
  }) {
    return MarketplaceFilter(
      query: query ?? this.query,
      listingType: clearListingType ? null : (listingType ?? this.listingType),
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      size: size ?? this.size,
      location: location ?? this.location,
      sort: sort ?? this.sort,
    );
  }

  Map<String, String> toQueryParameters() {
    return <String, String>{
      if (query.trim().isNotEmpty) 'q': query.trim(),
      if (listingType != null && listingType!.isNotEmpty)
        'listing_type': listingType!,
      if (minPrice.trim().isNotEmpty) 'min_price': minPrice.trim(),
      if (maxPrice.trim().isNotEmpty) 'max_price': maxPrice.trim(),
      if (size.trim().isNotEmpty) 'size': size.trim(),
      if (location.trim().isNotEmpty) 'location': location.trim(),
      if (sort.isNotEmpty && sort != 'newest') 'sort': sort,
    };
  }
}

class CartSummary {
  const CartSummary({required this.items, required this.total});

  final List<MarketplaceProduct> items;
  final double total;

  factory CartSummary.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] is List ? json['items'] as List : const [];
    return CartSummary(
      items: rawItems
          .whereType<Map>()
          .map((e) => MarketplaceProduct.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      total: _toDouble(json['total']),
    );
  }
}

class BarterOfferSummary {
  const BarterOfferSummary({
    required this.id,
    required this.status,
    required this.requestedProductName,
    required this.offeredProductName,
    required this.recipientUsername,
    required this.requestedProductImage,
  });

  final int id;
  final String status;
  final String requestedProductName;
  final String offeredProductName;
  final String recipientUsername;
  final String requestedProductImage;

  factory BarterOfferSummary.fromJson(Map<String, dynamic> json) {
    final requested = json['requested_product_detail'] is Map
        ? Map<String, dynamic>.from(json['requested_product_detail'] as Map)
        : const <String, dynamic>{};
    final offered = json['offered_product_detail'] is Map
        ? Map<String, dynamic>.from(json['offered_product_detail'] as Map)
        : const <String, dynamic>{};
    return BarterOfferSummary(
      id: _toInt(json['id']),
      status: (json['status'] ?? 'PENDING').toString(),
      requestedProductName:
          (requested['name'] ??
                  json['requested_product_name'] ??
                  'Barang Barter')
              .toString(),
      offeredProductName:
          (offered['name'] ?? json['offered_product_name'] ?? 'Barang Kamu')
              .toString(),
      recipientUsername:
          (json['recipient_username'] ??
                  requested['seller_username'] ??
                  'Penjual')
              .toString(),
      requestedProductImage: (requested['image'] ?? '').toString(),
    );
  }
}

String formatMarketplaceRupiah(double value) {
  final rounded = value.round().toString();
  final digits = rounded.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return 'Rp $digits';
}

int _toInt(dynamic value) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

double _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}
