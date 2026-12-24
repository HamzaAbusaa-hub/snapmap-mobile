import 'geo_point.dart';

/// A point of interest returned by the nearby_pois database function.
class NearbyPoi {
  const NearbyPoi({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.categoryName,
    required this.markerHue,
    required this.location,
    required this.distanceMeters,
    required this.photoCount,
    required this.createdAt,
    this.description,
    this.coverPhotoPath,
  });

  /// Reads one row of the JSON that Supabase returns.
  factory NearbyPoi.fromJson(Map<String, dynamic> json) {
    return NearbyPoi(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      categoryId: (json['category_id'] as num).toInt(),
      categoryName: json['category_name'] as String,
      markerHue: (json['marker_hue'] as num).toDouble(),
      location: GeoPoint(
        (json['lat'] as num).toDouble(),
        (json['lng'] as num).toDouble(),
      ),
      distanceMeters: (json['distance_m'] as num).toDouble(),
      photoCount: (json['photo_count'] as num?)?.toInt() ?? 0,
      coverPhotoPath: json['cover_photo_path'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  final String id;
  final String name;
  final String? description;
  final int categoryId;
  final String categoryName;

  /// Colour of the category on the map, as a hue from 0 to 359.
  final double markerHue;
  final GeoPoint location;

  /// Distance from the search centre, in metres.
  final double distanceMeters;
  final int photoCount;

  /// Storage path of the newest photo, or null when there are no photos.
  final String? coverPhotoPath;
  final DateTime createdAt;
}
