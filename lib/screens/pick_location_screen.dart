import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../models/geo_point.dart';

/// Lets the user move the map under a pin to choose where a new POI is
/// (SRS 3.2.4: "a pin that the user places or drags on the map").
class PickLocationScreen extends StatefulWidget {
  const PickLocationScreen({required this.start, super.key});

  final GeoPoint start;

  @override
  State<PickLocationScreen> createState() => _PickLocationScreenState();
}

class _PickLocationScreenState extends State<PickLocationScreen> {
  late LatLng _target = LatLng(widget.start.latitude, widget.start.longitude);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pick the place')),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(target: _target, zoom: 16),
            onCameraMove: (position) => _target = position.target,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
          ),
          // The pin stays in the middle; its tip marks the chosen point.
          IgnorePointer(
            child: Center(
              child: Transform.translate(
                offset: const Offset(0, -24),
                child: Icon(
                  Icons.location_on,
                  size: 48,
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ),
          ),
          const Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: Text('Move the map until the pin is on the place.'),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: FilledButton.icon(
              onPressed: () =>
                  Navigator.of(context)
                      .pop(GeoPoint(_target.latitude, _target.longitude)),
              icon: const Icon(Icons.check),
              label: const Text('Use this place'),
            ),
          ),
        ],
      ),
    );
  }
}
