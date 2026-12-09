import 'package:sirkula_mobile/core/api_client.dart';
import 'package:sirkula_mobile/features/discovery/discovery_models.dart';

class DiscoveryRepository {
  const DiscoveryRepository(this.api);

  final ApiClient api;

  Future<List<PredefinedLocation>> fetchLocations({String query = ''}) async {
    final trimmed = query.trim();
    final suffix = trimmed.isEmpty
        ? ''
        : '?${Uri(queryParameters: {'q': trimmed}).query}';
    final data = await api.get('marketplace/map/locations/$suffix');
    final items = _extractList(data);
    return items
        .whereType<Map>()
        .map((e) => PredefinedLocation.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<NearbyResult> fetchNearby({
    required double radiusKm,
    String? locationSlug,
    double? latitude,
    double? longitude,
    String? label,
    String query = '',
    String? listingType,
    bool useIpFallback = false,
  }) async {
    final params = <String, String>{
      'radius': radiusKm.toStringAsFixed(1),
      if (query.trim().isNotEmpty) 'q': query.trim(),
      if (listingType != null && listingType.isNotEmpty)
        'listing_type': listingType,
    };
    if (!useIpFallback) {
      if (locationSlug != null && locationSlug.isNotEmpty) {
        params['location'] = locationSlug;
      } else if (latitude != null && longitude != null) {
        params['lat'] = latitude.toStringAsFixed(6);
        params['lon'] = longitude.toStringAsFixed(6);
        if (label != null && label.trim().isNotEmpty) {
          params['label'] = label.trim();
        }
      }
    }
    final data = await api.get(
      'marketplace/map/nearby/?${Uri(queryParameters: params).query}',
    );
    if (data is Map) {
      return NearbyResult.fromJson(Map<String, dynamic>.from(data));
    }
    return NearbyResult(
      center: const MapCenter(
        latitude: -6.186486,
        longitude: 106.834091,
        label: 'Jakarta Pusat',
        source: 'fallback',
      ),
      radiusKm: radiusKm,
      query: query,
      stores: const [],
      listings: const [],
    );
  }

  Future<List<GeocodePlace>> geocode(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 3) return const [];
    final data = await api.get(
      'marketplace/map/geocode/?${Uri(queryParameters: {'q': trimmed}).query}',
    );
    final items = _extractList(data);
    return items
        .whereType<Map>()
        .map((e) => GeocodePlace.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<String> reverseGeocode(double latitude, double longitude) async {
    final query = Uri(
      queryParameters: {
        'lat': latitude.toStringAsFixed(6),
        'lon': longitude.toStringAsFixed(6),
      },
    ).query;
    final data = await api.get('marketplace/map/reverse-geocode/?$query');
    if (data is Map && data['result'] is Map) {
      final label = (data['result'] as Map)['label']?.toString() ?? '';
      if (label.isNotEmpty) return label;
    }
    return 'Lokasi dipilih';
  }

  Future<List<SavedPlace>> fetchSavedPlaces() async {
    final data = await api.get('marketplace/map/saved-places/');
    final items = _extractList(data);
    return items
        .whereType<Map>()
        .map((e) => SavedPlace.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<SavedPlace> createSavedPlace({
    required String name,
    required String addressLabel,
    required String notes,
    required double latitude,
    required double longitude,
  }) async {
    final data = await api.post('marketplace/map/saved-places/', {
      'name': name.trim(),
      'address_label': addressLabel.trim(),
      'notes': notes.trim(),
      'latitude': latitude.toStringAsFixed(2),
      'longitude': longitude.toStringAsFixed(2),
    });
    return SavedPlace.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<SavedPlace> updateSavedPlace({
    required int id,
    required String name,
    required String addressLabel,
    required String notes,
    required double latitude,
    required double longitude,
  }) async {
    final data = await api.put('marketplace/map/saved-places/$id/', {
      'name': name.trim(),
      'address_label': addressLabel.trim(),
      'notes': notes.trim(),
      'latitude': latitude.toStringAsFixed(2),
      'longitude': longitude.toStringAsFixed(2),
    });
    return SavedPlace.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> deleteSavedPlace(int id) async {
    await api.delete('marketplace/map/saved-places/$id/');
  }

  List<dynamic> _extractList(dynamic data) {
    if (data is List) return data;
    if (data is Map && data['results'] is List) {
      return data['results'] as List;
    }
    return const [];
  }
}
