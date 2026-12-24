import 'dart:math' as math;

import 'package:supabase_flutter/supabase_flutter.dart';

/// A row of the profiles table.
class Profile {
  const Profile({
    required this.id,
    this.displayName,
    this.bio,
    this.avatarPath,
  });

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
    id: json['id'] as String,
    displayName: json['display_name'] as String?,
    bio: json['bio'] as String?,
    avatarPath: json['avatar_path'] as String?,
  );

  final String id;
  final String? displayName;
  final String? bio;
  final String? avatarPath;
}

/// User profiles and account deletion. The app uses this interface so tests
/// can use a fake instead of Supabase.
abstract interface class ProfileRepository {
  Future<Profile?> fetchProfile(String userId);

  Future<void> updateProfile(
    String userId, {
    required String displayName,
    String? bio,
  });

  /// Deletes the user's photos, profile and account (SRS: Delete account).
  /// Places the user created stay on the map without a creator.
  Future<void> deleteAccount(String userId);
}

/// [ProfileRepository] that uses Supabase.
class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Profile?> fetchProfile(String userId) async {
    final row = await _client
        .from('profiles')
        .select('id, display_name, bio, avatar_path')
        .eq('id', userId)
        .maybeSingle();
    return row == null ? null : Profile.fromJson(row);
  }

  @override
  Future<void> updateProfile(
    String userId, {
    required String displayName,
    String? bio,
  }) async {
    await _client
        .from('profiles')
        // `?bio` adds the bio only when it is not null, so it isn't erased.
        .update({'display_name': displayName.trim(), 'bio': ?bio?.trim()})
        .eq('id', userId);
  }

  @override
  Future<void> deleteAccount(String userId) async {
    // 1. Photo files live in Storage, apart from the database, so remove them
    //    first, while the user is still signed in (the storage policy lets
    //    users delete only the files in their own folder).
    final rows = await _client
        .from('post_photos')
        .select('storage_path, posts!inner(user_id)')
        .eq('posts.user_id', userId);
    final paths = [for (final row in rows) row['storage_path'] as String];
    final avatar = (await fetchProfile(userId))?.avatarPath;
    if (avatar != null) paths.add(avatar);
    for (var i = 0; i < paths.length; i += 100) {
      final batch = paths.sublist(i, math.min(i + 100, paths.length));
      await _client.storage.from('photos').remove(batch);
    }

    // 2. The account. The database deletes the profile, posts and photo rows
    //    with it (on delete cascade). See supabase/migrations/0002.
    await _client.rpc('delete_my_account');

    // 3. Forget the session on this phone; the server one is already gone.
    await _client.auth.signOut(scope: SignOutScope.local);
  }
}
