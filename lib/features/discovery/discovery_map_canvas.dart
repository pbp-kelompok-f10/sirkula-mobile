import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:sirkula_mobile/features/discovery/discovery_models.dart';

class DiscoveryPalette {
  static const background = Color(0xFFFBF9F6);
  static const primary = Color(0xFF1C472F);
  static const heading = Color(0xFF20372B);
  static const muted = Color(0xFF657168);
  static const subtitle = Color(0xFF69756E);
  static const border = Color(0xFFD7E1D7);
  static const mintSurface = Color(0xFFE5F1E7);
  static const mapBackground = Color(0xFFEAEDE4);
  static const lime = Color(0xFFE1EF86);
}

class DiscoveryMapCanvas extends StatelessWidget {
  const DiscoveryMapCanvas({
    super.key,
    required this.mapController,
    required this.center,
    required this.radiusKm,
    required this.stores,
    required this.savedPlaces,
    required this.selectedStoreId,
    required this.onMapTap,
    required this.onStoreTap,
    required this.onSavedPlaceTap,
    required this.onLocateTap,
    required this.onSavePinTap,
    required this.isAuthenticated,
    this.showTiles = true,
  });

  final MapController mapController;
  final MapCenter center;
  final double radiusKm;
  final List<MapStore> stores;
  final List<SavedPlace> savedPlaces;
  final int? selectedStoreId;
  final void Function(double latitude, double longitude) onMapTap;
  final ValueChanged<MapStore> onStoreTap;
  final ValueChanged<SavedPlace> onSavedPlaceTap;
  final VoidCallback onLocateTap;
  final VoidCallback onSavePinTap;
  final bool isAuthenticated;
  final bool showTiles;

  void _zoomBy(double delta) {
    final camera = mapController.camera;
    final nextZoom = (camera.zoom + delta).clamp(4.0, 18.0);
    mapController.move(camera.center, nextZoom);
  }

  @override
  Widget build(BuildContext context) {
    final centerPoint = LatLng(center.latitude, center.longitude);
    return Container(
      color: DiscoveryPalette.mapBackground,
      child: Stack(
        children: [
          FlutterMap(
            mapController: mapController,
            options: MapOptions(
              initialCenter: centerPoint,
              initialZoom: 13,
              minZoom: 4,
              maxZoom: 18,
              backgroundColor: DiscoveryPalette.mapBackground,
              onTap: (_, point) => onMapTap(point.latitude, point.longitude),
            ),
            children: [
              if (showTiles)
                TileLayer(
                  urlTemplate: 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png',
                  subdomains: const ['a', 'b', 'c', 'd'],
                  userAgentPackageName: 'com.sirkula.mobile',
                ),
              CircleLayer(
                circles: [
                  CircleMarker(
                    point: centerPoint,
                    radius: radiusKm * 1000,
                    useRadiusInMeter: true,
                    color: DiscoveryPalette.primary.withValues(alpha: 0.1),
                    borderColor: DiscoveryPalette.primary.withValues(
                      alpha: 0.65,
                    ),
                    borderStrokeWidth: 2,
                  ),
                ],
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: centerPoint,
                    width: 22,
                    height: 22,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.18),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(4),
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          color: DiscoveryPalette.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                  for (final place in savedPlaces)
                    Marker(
                      point: LatLng(place.latitude, place.longitude),
                      width: 34,
                      height: 34,
                      child: GestureDetector(
                        onTap: () => onSavedPlaceTap(place),
                        child: Tooltip(
                          message: '${place.name} — ${place.addressLabel}',
                          child: Container(
                            decoration: BoxDecoration(
                              color: DiscoveryPalette.lime,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: DiscoveryPalette.primary,
                                width: 2,
                              ),
                            ),
                            child: const Icon(
                              Icons.bookmark,
                              size: 18,
                              color: DiscoveryPalette.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  for (var i = 0; i < stores.length; i++)
                    _buildStoreMarker(stores[i], i + 1),
                ],
              ),
            ],
          ),
          Positioned(
            left: 16,
            top: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                'Radius ${radiusKm == radiusKm.roundToDouble() ? radiusKm.toInt() : radiusKm.toStringAsFixed(1)} km',
                style: const TextStyle(
                  color: DiscoveryPalette.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          Positioned(
            right: 16,
            top: 14,
            child: Column(
              children: [
                _MapControlButton(
                  tooltip: 'Gunakan lokasi saya',
                  onTap: onLocateTap,
                  child: const Icon(
                    Icons.my_location,
                    size: 18,
                    color: DiscoveryPalette.primary,
                  ),
                ),
                const SizedBox(height: 8),
                _MapControlButton(
                  tooltip: isAuthenticated
                      ? 'Simpan titik ini'
                      : 'Login diperlukan untuk menyimpan tempat',
                  onTap: onSavePinTap,
                  child: Icon(
                    Icons.bookmark_add_outlined,
                    size: 18,
                    color: isAuthenticated
                        ? DiscoveryPalette.primary
                        : DiscoveryPalette.muted,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: 16,
            bottom: 24,
            child: Column(
              children: [
                _MapControlButton(
                  tooltip: 'Perbesar peta',
                  onTap: () => _zoomBy(1),
                  child: const Text(
                    '+',
                    style: TextStyle(
                      color: DiscoveryPalette.primary,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      height: 1,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                _MapControlButton(
                  tooltip: 'Perkecil peta',
                  onTap: () => _zoomBy(-1),
                  child: const Text(
                    '−',
                    style: TextStyle(
                      color: DiscoveryPalette.primary,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      height: 1,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 16,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(7),
              ),
              child: const Text(
                'Ketuk peta untuk pindah titik • OpenStreetMap',
                style: TextStyle(color: DiscoveryPalette.muted, fontSize: 9.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Marker _buildStoreMarker(MapStore store, int rank) {
    final isSelected = selectedStoreId == store.id;
    final size = isSelected ? 38.0 : 32.0;
    return Marker(
      point: LatLng(store.latitude, store.longitude),
      width: size,
      height: size,
      child: GestureDetector(
        onTap: () => onStoreTap(store),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? DiscoveryPalette.primary : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(
              color: isSelected ? Colors.white : DiscoveryPalette.primary,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.16),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            '$rank',
            style: TextStyle(
              color: isSelected ? Colors.white : DiscoveryPalette.primary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _MapControlButton extends StatelessWidget {
  const _MapControlButton({
    required this.tooltip,
    required this.onTap,
    required this.child,
  });

  final String tooltip;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: DiscoveryPalette.primary, width: 1.8),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: SizedBox(width: 44, height: 38, child: Center(child: child)),
        ),
      ),
    );
  }
}
