import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'auth_widgets.dart';

/// Real OpenStreetMap view for the address screen (360 x 191, radius 12).
/// Follows [point] whenever it changes; tapping the map reports the tapped
/// coordinates through [onTap].
class AuthLiveMap extends StatefulWidget {
  const AuthLiveMap({
    super.key,
    required this.point,
    required this.zoom,
    this.onTap,
  });

  final LatLng point;
  final double zoom;
  final ValueChanged<LatLng>? onTap;

  @override
  State<AuthLiveMap> createState() => _AuthLiveMapState();
}

class _AuthLiveMapState extends State<AuthLiveMap> {
  final _controller = MapController();

  @override
  void didUpdateWidget(covariant AuthLiveMap old) {
    super.didUpdateWidget(old);
    if (old.point != widget.point || old.zoom != widget.zoom) {
      try {
        _controller.move(widget.point, widget.zoom);
      } catch (_) {
        // map not attached yet; initialCenter already covers the first frame
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 191,
        width: double.infinity,
        child: FlutterMap(
          mapController: _controller,
          options: MapOptions(
            initialCenter: widget.point,
            initialZoom: widget.zoom,
            interactionOptions: InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
            onTap: (_, p) => widget.onTap?.call(p),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'id.sirkula.mobile',
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: widget.point,
                  width: 24,
                  height: 24,
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xff0084ff),
                      border: Border.all(color: sirkulaCream, width: 2),
                      boxShadow: const [
                        BoxShadow(color: Color(0x990084ff), blurRadius: 13.1),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            SimpleAttributionLayer(builder: (_) => const Text('OpenStreetMap')),
          ],
        ),
      ),
    );
  }
}
