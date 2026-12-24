import 'geo_point.dart';

/// One POI as the details screen shows it (database function poi_details).
class PoiDetails {
  const PoiDetails({
    required this.id,
    required this.name,
    required this.categoryId,
    required this.categoryName,
    required this.markerHue,
    required this.location,
    required this.photoCount,
    required this.createdAt,
    this.description,
    this.creatorName,
  });

  factory PoiDetails.fromJson(Map<String, dynamic> json) => PoiDetails(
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
    photoCount: (json['photo_count'] as num?)?.toInt() ?? 0,
    creatorName: json['creator_name'] as String?,
    createdAt: DateTime.parse(json['created_at'] as String),
  );

  final String id;
  final String name;
  final String? description;
  final int categoryId;
  final String categoryName;
  final double markerHue;
  final GeoPoint location;
  final int photoCount;

  /// Null when the person who added the place deleted their account.
  final String? creatorName;
  final DateTime createdAt;
}

/// A place with a similar name close by, for the duplicate warning.
class SimilarPoi {
  const SimilarPoi({
    required this.id,
    required this.name,
    required this.distanceMeters,
  });

  factory SimilarPoi.fromJson(Map<String, dynamic> json) => SimilarPoi(
    id: json['id'] as String,
    name: json['name'] as String,
    distanceMeters: (json['distance_m'] as num).toDouble(),
  );

  final String id;
  final String name;
  final double distanceMeters;
}
