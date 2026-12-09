import 'package:latlong2/latlong.dart';

import '../../core/api_client.dart';

/// A place that can be shown on the map and picked from the address dropdown.
class GeoPlace {
  const GeoPlace(this.label, this.detail, this.point);

  /// Text that fills the address field, e.g. "Depok, Jawa Barat".
  final String label;

  /// Secondary line shown in the dropdown.
  final String detail;
  final LatLng point;
}

/// Cities offered when the field is focused and still empty (works offline).
const popularCities = <GeoPlace>[
  GeoPlace('Jakarta', 'DKI Jakarta', LatLng(-6.2088, 106.8456)),
  GeoPlace('Depok', 'Jawa Barat', LatLng(-6.4025, 106.7942)),
  GeoPlace('Bogor', 'Jawa Barat', LatLng(-6.5950, 106.8166)),
  GeoPlace('Bekasi', 'Jawa Barat', LatLng(-6.2383, 106.9756)),
  GeoPlace('Tangerang', 'Banten', LatLng(-6.1783, 106.6319)),
  GeoPlace('Bandung', 'Jawa Barat', LatLng(-6.9175, 107.6191)),
  GeoPlace('Yogyakarta', 'DI Yogyakarta', LatLng(-7.7956, 110.3695)),
  GeoPlace('Semarang', 'Jawa Tengah', LatLng(-6.9667, 110.4167)),
  GeoPlace('Surabaya', 'Jawa Timur', LatLng(-7.2575, 112.7521)),
  GeoPlace('Denpasar', 'Bali', LatLng(-8.6705, 115.2126)),
  GeoPlace('Medan', 'Sumatera Utara', LatLng(3.5952, 98.6722)),
  GeoPlace('Makassar', 'Sulawesi Selatan', LatLng(-5.1477, 119.4327)),
];

GeoPlace _fromBackend(Map<String, dynamic> j) {
  final parts = (j['label'] as String? ?? '')
      .split(',')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();
  final label = parts.take(3).join(', ');
  final detail = parts.skip(3).where((e) => e != 'Indonesia').join(', ');
  return GeoPlace(
    label.isEmpty ? 'Lokasi dipilih' : label,
    detail,
    LatLng(double.parse('${j['latitude']}'), double.parse('${j['longitude']}')),
  );
}

/// Forward geocoding (alamat/kota -> koordinat) lewat proxy backend
/// `marketplace/map/geocode/`, bukan langsung ke Nominatim: aman dari CORS
/// di Flutter Web dan memakai User-Agent server.
/// Melempar error saat jaringan gagal; pemanggil kembali ke [popularCities].
Future<List<GeoPlace>> searchPlaces(ApiClient api, String query) async {
  final q = Uri.encodeQueryComponent(query);
  final data = await api.get('marketplace/map/geocode/?q=$q');
  final list = data is Map ? data['results'] : null;
  if (list is! List) return const [];
  return [
    for (final item in list)
      if (item is Map<String, dynamic>) _fromBackend(item),
  ];
}

/// Reverse geocoding (koordinat -> alamat) saat peta diketuk.
Future<GeoPlace?> reversePlace(ApiClient api, LatLng p) async {
  final data = await api.get(
    'marketplace/map/reverse-geocode/?lat=${p.latitude}&lon=${p.longitude}',
  );
  final result = data is Map ? data['result'] : null;
  if (result is! Map<String, dynamic>) return null;
  return _fromBackend({
    ...result,
    'latitude': p.latitude,
    'longitude': p.longitude,
  });
}
