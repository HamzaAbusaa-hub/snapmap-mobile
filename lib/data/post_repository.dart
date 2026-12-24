import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

/// One photo of a POI (view poi_photos).
class PoiPhoto {
  const PoiPhoto({
    required this.id,
    required this.postId,
    required this.storagePath,
    required this.userId,
    required this.createdAt,
    this.caption,
    this.uploaderName,
  });

  factory PoiPhoto.fromJson(Map<String, dynamic> json) => PoiPhoto(
    id: json['photo_id'] as String,
    postId: json['post_id'] as String,
    storagePath: json['storage_path'] as String,
    userId: json['user_id'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
    caption: json['caption'] as String?,
    uploaderName: json['uploader_name'] as String?,
  );

  final String id;
  final String postId;
  final String storagePath;
  final String userId;
  final DateTime createdAt;
  final String? caption;
  final String? uploaderName;
}

/// One of the user's own posts, for the profile screen.
class MyPost {
  const MyPost({
    required this.id,
    required this.poiId,
    required this.poiName,
    required this.createdAt,
    required this.photoPaths,
    this.caption,
  });

  factory MyPost.fromJson(Map<String, dynamic> json) {
    final photos =
        [
          for (final photo in json['post_photos'] as List<dynamic>)
            photo as Map<String, dynamic>,
        ]..sort(
          (a, b) => (a['sort_order'] as num).compareTo(b['sort_order'] as num),
        );
    final poi = json['pois'] as Map<String, dynamic>?;
    return MyPost(
      id: json['id'] as String,
      poiId: json['poi_id'] as String,
      poiName: poi?['name'] as String? ?? 'Unknown place',
      caption: json['caption'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      photoPaths: [for (final photo in photos) photo['storage_path'] as String],
    );
  }

  final String id;
  final String poiId;
  final String poiName;
  final String? caption;
  final DateTime createdAt;
  final List<String> photoPaths;
}

/// Posts and their photos. The app uses this interface so tests can use a
/// fake instead of Supabase.
abstract interface class PostRepository {
  /// The public web address of a photo in the "photos" bucket.
  String photoUrl(String storagePath);

  Future<List<PoiPhoto>> fetchPoiPhotos(String poiId);

  Future<List<MyPost>> fetchPostsBy(String userId);

  /// Uploads [photos] (compressed JPEGs) and creates one post with them.
  Future<void> createPost({
    required String userId,
    required String poiId,
    required List<Uint8List> photos,
    String? caption,
  });
}

/// [PostRepository] that uses the Supabase database and Storage.
class SupabasePostRepository implements PostRepository {
  SupabasePostRepository(this._client);

  final SupabaseClient _client;

  StorageFileApi get _bucket => _client.storage.from('photos');

  @override
  String photoUrl(String storagePath) => _bucket.getPublicUrl(storagePath);

  @override
  Future<List<PoiPhoto>> fetchPoiPhotos(String poiId) async {
    final rows = await _client
        .from('poi_photos')
        .select()
        .eq('poi_id', poiId)
        .order('created_at', ascending: false)
        .order('sort_order', ascending: true);
    return rows.map(PoiPhoto.fromJson).toList();
  }

  @override
  Future<List<MyPost>> fetchPostsBy(String userId) async {
    final rows = await _client
        .from('posts')
        .select(
          'id, poi_id, caption, created_at, pois(name), '
          'post_photos(storage_path, sort_order)',
        )
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return rows.map(MyPost.fromJson).toList();
  }

  @override
  Future<void> createPost({
    required String userId,
    required String poiId,
    required List<Uint8List> photos,
    String? caption,
  }) async {
    final text = caption?.trim() ?? '';
    final post = await _client
        .from('posts')
        .insert({
          'poi_id': poiId,
          'user_id': userId,
          'caption': text.isEmpty ? null : text,
        })
        .select('id')
        .single();
    final postId = post['id'] as String;

    // Files go to photos/<user id>/<post id>/<n>.jpg: the storage policy
    // only lets users write inside their own folder.
    final uploaded = <String>[];
    try {
      for (var i = 0; i < photos.length; i++) {
        final path = '$userId/$postId/$i.jpg';
        await _bucket.uploadBinary(
          path,
          photos[i],
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
        uploaded.add(path);
      }
      await _client.from('post_photos').insert([
        for (var i = 0; i < uploaded.length; i++)
          {'post_id': postId, 'storage_path': uploaded[i], 'sort_order': i},
      ]);
    } catch (_) {
      // Undo what was saved, so a failed upload leaves no half post behind.
      if (uploaded.isNotEmpty) {
        await _bucket.remove(uploaded).catchError((Object _) => <FileObject>[]);
      }
      await _client.from('posts').delete().eq('id', postId);
      rethrow;
    }
  }
}
