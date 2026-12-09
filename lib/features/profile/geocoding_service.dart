import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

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

GeoPlace _fromNominatim(Map<String, dynamic> j) {
  final parts = (j['display_name'] as String? ?? '')
      .split(',')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();
  final label = parts.take(3).join(', ');
  final detail = parts.skip(3).where((e) => e != 'Indonesia').join(', ');
  return GeoPlace(
    label,
    detail,
    LatLng(double.parse('${j['lat']}'), double.parse('${j['lon']}')),
  );
}

/// Forward geocoding (address / city -> coordinates) with OpenStreetMap Nominatim.
/// Throws on network errors; callers should fall back to [popularCities].
Future<List<GeoPlace>> searchPlaces(String query) async {
  final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
    'q': query,
    'format': 'jsonv2',
    'countrycodes': 'id',
    'limit': '6',
    'accept-language': 'id',
  });
  final res = await http.get(uri).timeout(const Duration(seconds: 8));
  if (res.statusCode != 200) {
    throw Exception('Geocoding failed (${res.statusCode})');
  }
  final list = jsonDecode(res.body) as List;
  return list.map((e) => _fromNominatim(e as Map<String, dynamic>)).toList();
}

/// Reverse geocoding (coordinates -> address) for taps on the map.
Future<GeoPlace?> reversePlace(LatLng p) async {
  final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
    'lat': '${p.latitude}',
    'lon': '${p.longitude}',
    'format': 'jsonv2',
    'zoom': '16',
    'accept-language': 'id',
  });
  final res = await http.get(uri).timeout(const Duration(seconds: 8));
  if (res.statusCode != 200) return null;
  final j = jsonDecode(res.body) as Map<String, dynamic>;
  if (j['display_name'] == null) return null;
  final place = _fromNominatim({...j, 'lat': p.latitude, 'lon': p.longitude});
  return place;
}
