import 'package:flutter_test/flutter_test.dart';
import 'package:snapmap/models/geo_point.dart';
import 'package:snapmap/models/nearby_poi.dart';

void main() {
  test('reads a row returned by the nearby_pois function', () {
    final poi = NearbyPoi.fromJson({
      'id': 'b5c1f6a2-0000-4000-8000-000000000001',
      'name': 'Rainbow Street',
      'description': null,
      'category_id': 2,
      'category_name': 'Urban',
      'marker_hue': 210,
      'lat': 31.9497,
      'lng': 35.9225,
      'distance_m': 226.7,
      'photo_count': 0,
      'cover_photo_path': null,
      'created_at': '2026-12-24T10:00:00+00:00',
    });

    expect(poi.name, 'Rainbow Street');
    expect(poi.categoryId, 2);
    expect(poi.markerHue, 210.0);
    expect(poi.location, const GeoPoint(31.9497, 35.9225));
    expect(poi.distanceMeters, 226.7);
    expect(poi.photoCount, 0);
    expect(poi.coverPhotoPath, isNull);
    expect(poi.createdAt, DateTime.utc(2026, 12, 24, 10));
  });
}
