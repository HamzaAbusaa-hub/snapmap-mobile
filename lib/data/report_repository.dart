import 'package:supabase_flutter/supabase_flutter.dart';

/// Why a photo or POI is reported (SRS 3.2.6). [apiValue] matches the check
/// constraint on the reports table.
enum ReportReason {
  inappropriate('inappropriate', 'Inappropriate content'),
  spam('spam', 'Spam'),
  copyright('copyright', 'Copyright problem'),
  wrongLocation('wrong_location', 'Wrong location');

  const ReportReason(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

/// Reports of photos and POIs. The app uses this interface so tests can use
/// a fake instead of Supabase.
abstract interface class ReportRepository {
  /// Saves a report of a POI or a photo (exactly one of them). Returns false
  /// when this user already reported the same item.
  Future<bool> report({
    required String userId,
    required ReportReason reason,
    String? poiId,
    String? photoId,
  });
}

/// [ReportRepository] that uses Supabase.
class SupabaseReportRepository implements ReportRepository {
  SupabaseReportRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<bool> report({
    required String userId,
    required ReportReason reason,
    String? poiId,
    String? photoId,
  }) async {
    try {
      await _client.from('reports').insert({
        'reporter_id': userId,
        'reason': reason.apiValue,
        'poi_id': poiId,
        'photo_id': photoId,
      });
      return true;
    } on PostgrestException catch (error) {
      // 23505 = unique violation: the user reported this item before.
      if (error.code == '23505') return false;
      rethrow;
    }
  }
}
