class PredefinedLocation {
  const PredefinedLocation({
    required this.name,
    required this.slug,
    required this.regionType,
    required this.address,
    required this.latitude,
    required this.longitude,
  });

  final String name;
  final String slug;
  final String regionType;
  final String address;
  final double latitude;
  final double longitude;

  String get regionTypeLabel {
    if (regionType == 'regency') return 'Kabupaten';
    if (regionType == 'city') return 'Kota';
    return 'Wilayah';
  }

  factory PredefinedLocation.fromJson(Map<String, dynamic> json) {
    return PredefinedLocation(
      name: (json['name'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      regionType: (json['region_type'] ?? 'city').toString(),
      address: (json['address'] ?? json['address_label'] ?? '').toString(),
      latitude: _parseDouble(json['latitude']),
      longitude: _parseDouble(json['longitude']),
    );
  }
}

class GeocodePlace {
  const GeocodePlace({
    required this.label,
    required this.latitude,
    required this.longitude,
  });

  final String label;
  final double latitude;
  final double longitude;

  factory GeocodePlace.fromJson(Map<String, dynamic> json) {
    return GeocodePlace(
      label: (json['label'] ?? json['display_name'] ?? '').toString(),
      latitude: _parseDouble(json['latitude']),
      longitude: _parseDouble(json['longitude']),
    );
  }
}

class SavedPlace {
  const SavedPlace({
    required this.id,
    required this.name,
    required this.addressLabel,
    required this.notes,
    required this.latitude,
    required this.longitude,
  });

  final int id;
  final String name;
  final String addressLabel;
  final String notes;
  final double latitude;
  final double longitude;

  factory SavedPlace.fromJson(Map<String, dynamic> json) {
    return SavedPlace(
      id: _parseInt(json['id']),
      name: (json['name'] ?? '').toString(),
      addressLabel: (json['address_label'] ?? '').toString(),
      notes: (json['notes'] ?? '').toString(),
      latitude: _parseDouble(json['latitude']),
      longitude: _parseDouble(json['longitude']),
    );
  }
}

class MapCenter {
  const MapCenter({
    required this.latitude,
    required this.longitude,
    required this.label,
    required this.source,
  });

  final double latitude;
  final double longitude;
  final String label;
  final String source;

  factory MapCenter.fromJson(Map<String, dynamic> json) {
    return MapCenter(
      latitude: _parseDouble(json['latitude'], fallback: -6.186486),
      longitude: _parseDouble(json['longitude'], fallback: 106.834091),
      label: (json['label'] ?? 'Jakarta Pusat').toString(),
      source: (json['source'] ?? 'predefined').toString(),
    );
  }
}

class MapStore {
  const MapStore({
    required this.id,
    required this.name,
    required this.slug,
    required this.description,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
  });

  final int id;
  final String name;
  final String slug;
  final String description;
  final String address;
  final double latitude;
  final double longitude;
  final double distanceKm;

  int get estimatedMinutes => (distanceKm * 4.5).round().clamp(1, 180);

  factory MapStore.fromJson(Map<String, dynamic> json) {
    return MapStore(
      id: _parseInt(json['id']),
      name: (json['name'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      latitude: _parseDouble(json['latitude']),
      longitude: _parseDouble(json['longitude']),
      distanceKm: _parseDouble(json['distance_km']),
    );
  }
}

class MapListing {
  const MapListing({
    required this.id,
    required this.title,
    required this.slug,
    required this.description,
    required this.listingType,
    required this.listingTypeLabel,
    required this.price,
    required this.imageUrl,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
    required this.storeId,
    required this.storeName,
    required this.storeSlug,
  });

  final int id;
  final String title;
  final String slug;
  final String description;
  final String listingType;
  final String listingTypeLabel;
  final double? price;
  final String imageUrl;
  final double latitude;
  final double longitude;
  final double distanceKm;
  final int storeId;
  final String storeName;
  final String storeSlug;

  bool get isBarter => listingType.toLowerCase() == 'barter';

  factory MapListing.fromJson(Map<String, dynamic> json) {
    final store = json['store'] is Map
        ? Map<String, dynamic>.from(json['store'] as Map)
        : const <String, dynamic>{};
    final rawPrice = json['price'];
    return MapListing(
      id: _parseInt(json['id']),
      title: (json['title'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      listingType: (json['listing_type'] ?? 'thrift').toString(),
      listingTypeLabel: (json['listing_type_label'] ?? 'Thrift').toString(),
      price: rawPrice == null || rawPrice.toString().isEmpty
          ? null
          : double.tryParse(rawPrice.toString()),
      imageUrl: (json['image_url'] ?? '').toString(),
      latitude: _parseDouble(json['latitude']),
      longitude: _parseDouble(json['longitude']),
      distanceKm: _parseDouble(json['distance_km']),
      storeId: _parseInt(store['id']),
      storeName: (store['name'] ?? '').toString(),
      storeSlug: (store['slug'] ?? '').toString(),
    );
  }
}

class NearbyResult {
  const NearbyResult({
    required this.center,
    required this.radiusKm,
    required this.query,
    required this.stores,
    required this.listings,
  });

  final MapCenter center;
  final double radiusKm;
  final String query;
  final List<MapStore> stores;
  final List<MapListing> listings;

  factory NearbyResult.fromJson(Map<String, dynamic> json) {
    final rawCenter = json['center'] is Map
        ? Map<String, dynamic>.from(json['center'] as Map)
        : const <String, dynamic>{};
    final rawStores = json['stores'] is List
        ? json['stores'] as List
        : const [];
    final rawListings = json['listings'] is List
        ? json['listings'] as List
        : const [];
    return NearbyResult(
      center: MapCenter.fromJson(rawCenter),
      radiusKm: _parseDouble(json['radius_km'], fallback: 3),
      query: (json['query'] ?? '').toString(),
      stores: rawStores
          .whereType<Map>()
          .map((e) => MapStore.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      listings: rawListings
          .whereType<Map>()
          .map((e) => MapListing.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

double _parseDouble(dynamic value, {double fallback = 0}) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

int _parseInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}
