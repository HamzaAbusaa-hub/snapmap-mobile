import 'dart:math' as math;

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/explore_controller.dart';
import '../models/geo_point.dart';
import '../models/nearby_poi.dart';
import '../utils/format.dart';
import '../utils/map_math.dart';

/// The Google map on Explore: a marker for each place, coloured by category,
/// and a circle that shows the search radius.
///
/// [bottomFraction] is the part of the map covered by the list sheet, so the
/// camera centres on the part the user can see.
class PoiMap extends StatefulWidget {
  const PoiMap({
    required this.explore,
    required this.onOpenPoi,
    this.bottomFraction = 0,
    super.key,
  });

  final ExploreController explore;

  /// Opens a place's page when its info window is tapped.
  final ValueChanged<NearbyPoi> onOpenPoi;
  final double bottomFraction;

  @override
  State<PoiMap> createState() => _PoiMapState();
}

class _PoiMapState extends State<PoiMap> {
  GoogleMapController? _map;
  Size _size = Size.zero;

  // What the camera shows now, so it only moves when something changes.
  GeoPoint? _shownCenter;
  int? _shownRadiusKm;
  String? _shownSelection;

  /// True when the user tapped a marker: Google Maps moves to it by itself.
  bool _selectedFromMap = false;

  @override
  void didUpdateWidget(PoiMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateCamera(animate: true);
  }

  /// Moves the camera when the search centre, the radius or the selected
  /// place has changed since the last time.
  void _updateCamera({required bool animate}) {
    final map = _map;
    if (map == null || _size.isEmpty) return;
    final explore = widget.explore;

    final selected = explore.selectedPoi;
    if (selected?.id != _shownSelection) {
      _shownSelection = selected?.id;
      if (selected != null) {
        if (_selectedFromMap) {
          _selectedFromMap = false; // The map is already showing it.
        } else {
          final target = _latLng(selected.location);
          _move(map, CameraUpdate.newLatLngZoom(target, 15), animate);
          _quietly(map.showMarkerInfoWindow(MarkerId(selected.id)));
        }
        return;
      }
    }

    if (explore.center != _shownCenter || explore.radiusKm != _shownRadiusKm) {
      _shownCenter = explore.center;
      _shownRadiusKm = explore.radiusKm;
      final update = CameraUpdate.newCameraPosition(_cameraFor(explore));
      _move(map, update, animate);
    }
  }

  void _move(GoogleMapController map, CameraUpdate update, bool animate) {
    _quietly(animate ? map.animateCamera(update) : map.moveCamera(update));
  }

  /// A map call can fail while the map is closing; that is not worth a crash.
  void _quietly(Future<void> call) {
    call.catchError((Object error) => debugPrint('Map: $error'));
  }

  /// Centre on the search centre, zoomed so the whole radius circle fits.
  CameraPosition _cameraFor(ExploreController explore) {
    final visibleHeight = _size.height * (1 - widget.bottomFraction);
    return CameraPosition(
      target: _latLng(explore.center),
      zoom: zoomToFitRadius(
        radiusMeters: explore.radiusKm * 1000.0,
        latitude: explore.center.latitude,
        visibleSize: math.min(_size.width, visibleHeight),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final explore = widget.explore;
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        _size = constraints.biggest;
        return GoogleMap(
          initialCameraPosition: _cameraFor(explore),
          onMapCreated: (controller) {
            _map = controller;
            // Make the camera match the search as it is now.
            _shownCenter = null;
            _shownRadiusKm = null;
            _updateCamera(animate: false);
          },
          padding: EdgeInsets.only(
            bottom: _size.height * widget.bottomFraction,
          ),
          myLocationEnabled: explore.hasUserLocation,
          zoomControlsEnabled: false,
          mapToolbarEnabled: false,
          markers: {for (final poi in explore.pois) _marker(poi)},
          circles: {
            Circle(
              circleId: const CircleId('search-radius'),
              center: _latLng(explore.center),
              radius: explore.radiusKm * 1000.0,
              strokeWidth: 2,
              strokeColor: colors.primary,
              fillColor: colors.primary.withValues(alpha: 0.08),
            ),
          },
          onTap: (_) => explore.selectPoi(null),
        );
      },
    );
  }

  final Map<double, BitmapDescriptor> _icons = {};

  Marker _marker(NearbyPoi poi) {
    final hue = poi.markerHue % 360;
    return Marker(
      markerId: MarkerId(poi.id),
      position: _latLng(poi.location),
      // One icon object per colour, so unchanged markers are not re-sent.
      icon: _icons.putIfAbsent(
        hue,
        () => BitmapDescriptor.defaultMarkerWithHue(hue),
      ),
      infoWindow: InfoWindow(
        title: poi.name,
        snippet:
            '${poi.categoryName} · ${formatDistance(poi.distanceMeters)}'
            ' · tap for details',
        onTap: () => widget.onOpenPoi(poi),
      ),
      onTap: () {
        if (widget.explore.selectedPoiId != poi.id) _selectedFromMap = true;
        widget.explore.selectPoi(poi);
      },
    );
  }

  static LatLng _latLng(GeoPoint point) =>
      LatLng(point.latitude, point.longitude);
}
