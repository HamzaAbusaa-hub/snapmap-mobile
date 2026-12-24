/// A POI category such as Nature or Food (table: categories).
class PoiCategory {
  const PoiCategory({
    required this.id,
    required this.name,
    required this.markerHue,
  });

  factory PoiCategory.fromJson(Map<String, dynamic> json) {
    return PoiCategory(
      id: json['id'] as int,
      name: json['name'] as String,
      markerHue: (json['marker_hue'] as num).toDouble(),
    );
  }

  final int id;
  final String name;

  /// Google Maps marker colour, 0-360.
  final double markerHue;
}
