import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/poi_category.dart';

/// Where the app gets POI categories from. Screens depend on this
/// interface, so tests can pass a fake instead of the real backend.
abstract interface class CategoryRepository {
  Future<List<PoiCategory>> fetchAll();
}

/// Reads the categories table from Supabase.
class SupabaseCategoryRepository implements CategoryRepository {
  SupabaseCategoryRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<PoiCategory>> fetchAll() async {
    // The Dart client sorts in descending order unless told otherwise.
    final rows = await _client
        .from('categories')
        .select('id, name, marker_hue')
        .order('id', ascending: true);
    return rows.map(PoiCategory.fromJson).toList();
  }
}
