import 'dart:math' as math;

/// The Google Maps zoom level that fits a circle of [radiusMeters] around a
/// point at [latitude] into [visibleSize] logical pixels (the smaller side of
/// the part of the map the user can see), with a small margin.
double zoomToFitRadius({
  required double radiusMeters,
  required double latitude,
  required double visibleSize,
}) {
  // At zoom 0 one 256-pixel tile shows the whole Earth: 156543 m per pixel at
  // the equator. Every zoom level halves the metres per pixel.
  const metersPerPixelAtZoom0 = 156543.03392;
  final metersPerPixelNeeded = radiusMeters * 2 * 1.2 / visibleSize;
  final scale =
      metersPerPixelAtZoom0 *
      math.cos(latitude * math.pi / 180) /
      metersPerPixelNeeded;
  final zoom = math.log(scale) / math.ln2;
  return zoom.clamp(3, 17).toDouble();
}
