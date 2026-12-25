import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../models/listing_map_pin.dart';
import '../../models/map_bounds.dart';
import '../home/home_style.dart';
import 'map_pin.dart';
import 'map_style.dart';

const mapPackageName = 'serge.ahouansinou.eguardimmo';

MapBounds boundsOf(MapCamera camera) {
  final visible = camera.visibleBounds;
  return MapBounds(
    south: visible.south,
    west: visible.west,
    north: visible.north,
    east: visible.east,
  );
}

/// Fond de carte, repère de l'utilisateur et épingles ; l'épingle choisie est
/// dessinée en dernier pour rester au-dessus des autres.
class const MapCanvas({
  super.key,
  required final MapController controller,
  required final LatLng initialCenter,
  required final double initialZoom,
  required final String urlTemplate,
  required final TileProvider tileProvider,
  required final List<ListingMapPin> pins,
  required final String? selectedRef,
  required final ({double latitude, double longitude})? me,
  required final ValueChanged<ListingMapPin> onPin,
  required final VoidCallback onMapTap,
  required final VoidCallback onReady,
  required final ValueChanged<MapCamera> onCamera,
}) extends StatelessWidget {
  static const minZoom = 7.0;
  static const maxZoom = 18.0;

  @override
  Widget build(BuildContext context) {
    final ordered = [
      for (final pin in pins)
        if (pin.ref != selectedRef) pin,
      for (final pin in pins)
        if (pin.ref == selectedRef) pin,
    ];
    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: initialCenter,
        initialZoom: initialZoom,
        minZoom: minZoom,
        maxZoom: maxZoom,
        backgroundColor: MapColors.water,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
        onMapReady: onReady,
        onTap: (_, _) => onMapTap(),
        onPositionChanged: (camera, _) => onCamera(camera),
      ),
      children: [
        TileLayer(
          urlTemplate: urlTemplate,
          userAgentPackageName: mapPackageName,
          tileProvider: tileProvider,
          maxNativeZoom: 19,
        ),
        if (me != null)
          MarkerLayer(
            markers: [
              Marker(
                point: LatLng(me!.latitude, me!.longitude),
                width: 16,
                height: 16,
                child: const IgnorePointer(child: _MeDot()),
              ),
            ],
          ),
        MarkerLayer(
          markers: [for (final pin in ordered) _marker(pin, selectedRef)],
        ),
      ],
    );
  }

  Marker _marker(ListingMapPin pin, String? selectedRef) {
    final width = MapPinView.markerWidth(MapPinView.priceLabel(pin));
    const height = MapPinView.markerHeight;
    return Marker(
      key: ValueKey(pin.ref),
      point: LatLng(pin.latitude, pin.longitude),
      width: width,
      height: height,
      alignment: Marker.computePixelAlignment(
        width: width,
        height: height,
        left: width / 2,
        top: height - MapLayout.pinHitPadding,
      ),
      child: MapPinView(
        pin: pin,
        selected: pin.ref == selectedRef,
        onTap: () => onPin(pin),
      ),
    );
  }
}

class const _MeDot() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Votre position',
    child: const DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: HomeColors.accentFill,
      ),
    ),
  );
}
