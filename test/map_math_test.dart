import 'package:flutter_test/flutter_test.dart';
import 'package:snapmap/utils/map_math.dart';

void main() {
  double zoomFor(double radiusMeters) => zoomToFitRadius(
    radiusMeters: radiusMeters,
    latitude: 32,
    visibleSize: 300,
  );

  test('fits the search radius on a phone screen', () {
    expect(zoomFor(10000), closeTo(10.7, 0.05));
    expect(zoomFor(1000), closeTo(14.02, 0.05));
  });

  test('a bigger radius zooms out', () {
    expect(zoomFor(25000), lessThan(zoomFor(10000)));
    expect(zoomFor(5000), greaterThan(zoomFor(10000)));
  });

  test('stays between zoom 3 and 17', () {
    expect(zoomFor(1), 17);
    expect(zoomFor(100000000), 3);
  });
}
