import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/geo_point.dart';
import '../models/nearby_poi.dart';

/// How the nearby list is ordered (SRS: nearest, newest, most photos).
enum PoiSort {
  nearest('nearest', 'Nearest'),
  newest('newest', 'Newest'),
  mostPhotos('most_photos', 'Most photos');

  const PoiSort(this.apiValue, this.label);

  /// The value the nearby_pois database function expects.
  final String apiValue;

  /// The text shown in the app.
  final String label;
}

/// A search for places around [center].
class NearbyQuery {
  const NearbyQuery({
    required this.center,
    this.radiusMeters = 10000,
    this.categoryIds = const {},
    this.search,
    this.sort = PoiSort.nearest,
    this.limit = 20,
    this.offset = 0,
  });

  final GeoPoint center;
  final int radiusMeters;

  /// Only these categories; empty means all categories.
  final Set<int> categoryIds;

  /// Part of the place name to look for, or null for any name.
  final String? search;
  final PoiSort sort;
  final int limit;
  final int offset;
}

/// Reads points of interest. The app uses this interface so tests can use a
/// fake instead of Supabase.
abstract interface class PoiRepository {
  Future<List<NearbyPoi>> fetchNearby(NearbyQuery query);
}

/// Reads points of interest from Supabase.
class SupabasePoiRepository implements PoiRepository {
  SupabasePoiRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<NearbyPoi>> fetchNearby(NearbyQuery query) async {
    final search = query.search?.trim() ?? '';
    // Calls the nearby_pois function from supabase/migrations (a PostGIS
    // distance query that runs inside the database).
    final List<dynamic> rows = await _client.rpc(
      'nearby_pois',
      params: {
        'p_lat': query.center.latitude,
        'p_lng': query.center.longitude,
        'p_radius_m': query.radiusMeters,
        'p_category_ids': query.categoryIds.isEmpty
            ? null
            : query.categoryIds.toList(),
        'p_search': search.isEmpty ? null : search,
        'p_sort': query.sort.apiValue,
        'p_limit': query.limit,
        'p_offset': query.offset,
      },
    );
    return rows
        .map((row) => NearbyPoi.fromJson(row as Map<String, dynamic>))
        .toList();
  }
}
