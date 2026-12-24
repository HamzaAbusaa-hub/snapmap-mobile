import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:snapmap/app.dart';
import 'package:snapmap/data/auth_repository.dart';
import 'package:snapmap/data/category_repository.dart';
import 'package:snapmap/data/poi_repository.dart';
import 'package:snapmap/data/post_repository.dart';
import 'package:snapmap/data/profile_repository.dart';
import 'package:snapmap/data/report_repository.dart';
import 'package:snapmap/models/geo_point.dart';
import 'package:snapmap/models/nearby_poi.dart';
import 'package:snapmap/models/poi_category.dart';
import 'package:snapmap/models/poi_details.dart';
import 'package:snapmap/screens/explore_screen.dart';
import 'package:snapmap/services/location_service.dart';
import 'package:snapmap/services/onboarding_store.dart';
import 'package:snapmap/services/photo_picker.dart';

/// Where the fake phone is in the tests: JUST campus, Irbid.
const testPhonePosition = GeoPoint(32.4950, 35.9912);

/// Makes a place for the tests.
NearbyPoi testPoi(
  String name, {
  int categoryId = 1,
  String categoryName = 'Nature',
  double markerHue = 120,
  double distanceMeters = 500,
  int photoCount = 0,
}) {
  return NearbyPoi(
    id: name,
    name: name,
    categoryId: categoryId,
    categoryName: categoryName,
    markerHue: markerHue,
    location: testPhonePosition,
    distanceMeters: distanceMeters,
    photoCount: photoCount,
    createdAt: DateTime.utc(2026, 12, 24),
  );
}

/// Two places: a Nature place 350 m away and a Food place 1.2 km away.
List<NearbyPoi> samplePois() => [
  testPoi('Campus Garden', distanceMeters: 350, photoCount: 3),
  testPoi(
    'Shawarma Corner',
    categoryId: 4,
    categoryName: 'Food',
    markerHue: 0,
    distanceMeters: 1200,
    photoCount: 1,
  ),
];

/// Returns two categories (or fails) instead of calling Supabase.
class FakeCategoryRepository implements CategoryRepository {
  FakeCategoryRepository({this.fail = false});

  bool fail;

  @override
  Future<List<PoiCategory>> fetchAll() async {
    if (fail) throw Exception('offline');
    return const [
      PoiCategory(id: 1, name: 'Nature', markerHue: 120),
      PoiCategory(id: 4, name: 'Food', markerHue: 0),
    ];
  }
}

/// Filters a fixed list of places the way the database would, and remembers
/// every search it was asked for.
class FakePoiRepository implements PoiRepository {
  FakePoiRepository({List<NearbyPoi>? pois, this.fail = false})
    : pois = pois ?? samplePois();

  List<NearbyPoi> pois;
  bool fail;
  final List<NearbyQuery> queries = [];

  NearbyQuery get lastQuery => queries.last;

  @override
  Future<List<NearbyPoi>> fetchNearby(NearbyQuery query) async {
    queries.add(query);
    if (fail) throw Exception('offline');
    return pois
        .where((poi) => poi.distanceMeters <= query.radiusMeters)
        .where(
          (poi) =>
              query.categoryIds.isEmpty ||
              query.categoryIds.contains(poi.categoryId),
        )
        .skip(query.offset)
        .take(query.limit)
        .toList();
  }

  /// What findSimilar answers (empty = no duplicate warning).
  List<SimilarPoi> similar = [];
  final List<String> createdNames = [];

  @override
  Future<List<SimilarPoi>> findSimilar({
    required String name,
    required GeoPoint location,
  }) async => similar;

  @override
  Future<String> createPoi({
    required String name,
    required int categoryId,
    required GeoPoint location,
    String? description,
  }) async {
    createdNames.add(name.trim());
    final poi = NearbyPoi(
      id: 'new-${createdNames.length}',
      name: name.trim(),
      description: description,
      categoryId: categoryId,
      categoryName: categoryId == 4 ? 'Food' : 'Nature',
      markerHue: categoryId == 4 ? 0 : 120,
      location: location,
      distanceMeters: 0,
      photoCount: 0,
      createdAt: DateTime.utc(2026, 12, 24),
    );
    pois = [...pois, poi];
    return poi.id;
  }

  @override
  Future<PoiDetails?> fetchDetails(String poiId) async {
    for (final poi in pois) {
      if (poi.id != poiId) continue;
      return PoiDetails(
        id: poi.id,
        name: poi.name,
        description: poi.description,
        categoryId: poi.categoryId,
        categoryName: poi.categoryName,
        markerHue: poi.markerHue,
        location: poi.location,
        photoCount: poi.photoCount,
        creatorName: 'Hamza',
        createdAt: poi.createdAt,
      );
    }
    return null;
  }
}

/// Posts kept in memory.
class FakePostRepository implements PostRepository {
  final Map<String, List<PoiPhoto>> photosByPoi = {};
  final List<MyPost> created = [];
  bool fail = false;

  @override
  String photoUrl(String storagePath) => 'https://example.com/$storagePath';

  @override
  Future<List<PoiPhoto>> fetchPoiPhotos(String poiId) async =>
      photosByPoi[poiId] ?? const [];

  @override
  Future<List<MyPost>> fetchPostsBy(String userId) async => created;

  @override
  Future<void> createPost({
    required String userId,
    required String poiId,
    required List<Uint8List> photos,
    String? caption,
  }) async {
    if (fail) throw Exception('offline');
    final postId = 'post-${created.length + 1}';
    final paths = [
      for (var i = 0; i < photos.length; i++) '$userId/$postId/$i.jpg',
    ];
    created.add(
      MyPost(
        id: postId,
        poiId: poiId,
        poiName: 'Campus Garden',
        caption: caption,
        createdAt: DateTime.utc(2026, 12, 24),
        photoPaths: paths,
      ),
    );
    photosByPoi.putIfAbsent(poiId, () => []).addAll([
      for (final path in paths)
        PoiPhoto(
          id: path,
          postId: postId,
          storagePath: path,
          userId: userId,
          createdAt: DateTime.utc(2026, 12, 24),
          caption: caption,
          uploaderName: 'Hamza',
        ),
    ]);
  }
}

/// Reports kept in memory; the same item can be reported once.
class FakeReportRepository implements ReportRepository {
  final List<(ReportReason, String?, String?)> reports = [];

  @override
  Future<bool> report({
    required String userId,
    required ReportReason reason,
    String? poiId,
    String? photoId,
  }) async {
    if (reports.any((r) => r.$2 == poiId && r.$3 == photoId)) return false;
    reports.add((reason, poiId, photoId));
    return true;
  }
}

/// Gives tiny pictures instead of opening the camera or the gallery.
class FakePhotoPicker implements PhotoPicker {
  /// A valid 1 x 1 pixel PNG.
  static final pixel = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
  );

  int galleryCount = 2;

  @override
  Future<Uint8List?> takePhoto() async => pixel;

  @override
  Future<List<Uint8List>> pickFromGallery({required int max}) async => [
    for (var i = 0; i < galleryCount && i < max; i++) pixel,
  ];
}

/// Answers a search only when the test says so, to act like a slow network.
class ControlledPoiRepository extends FakePoiRepository {
  final List<(NearbyQuery, Completer<List<NearbyPoi>>)> requests = [];

  @override
  Future<List<NearbyPoi>> fetchNearby(NearbyQuery query) {
    final completer = Completer<List<NearbyPoi>>();
    requests.add((query, completer));
    return completer.future;
  }
}

/// Pretends to be the phone's GPS.
class FakeLocationService implements LocationService {
  FakeLocationService([
    this.result = const LocationResult.found(testPhonePosition),
  ]);

  LocationResult result;

  /// The askPermission value of every call, in order.
  final List<bool> askPermissionCalls = [];

  /// Every settings screen the app tried to open.
  final List<LocationProblem> openedSettings = [];

  @override
  Future<LocationResult> currentLocation({bool askPermission = true}) async {
    askPermissionCalls.add(askPermission);
    return result;
  }

  @override
  Future<void> openSettingsFor(LocationProblem problem) async {
    openedSettings.add(problem);
  }
}

/// The test user's id and the only password the fake accepts.
const testUserId = 'user-1';
const testPassword = 'secret123';

/// Profiles kept in memory, by user id.
class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({Map<String, Profile>? profiles})
    : profiles = profiles ?? {};

  final Map<String, Profile> profiles;
  final List<String> deletedUsers = [];

  /// Called by [FakeAuthRepository] when an account is deleted.
  void Function()? onAccountDeleted;

  @override
  Future<Profile?> fetchProfile(String userId) async => profiles[userId];

  @override
  Future<void> updateProfile(
    String userId, {
    required String displayName,
    String? bio,
  }) async {
    profiles[userId] = Profile(
      id: userId,
      displayName: displayName,
      bio: bio ?? profiles[userId]?.bio,
    );
  }

  @override
  Future<void> deleteAccount(String userId) async {
    deletedUsers.add(userId);
    profiles.remove(userId);
    onAccountDeleted?.call();
  }
}

/// Accounts kept in memory. Sign-in works with [testPassword] only.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.profiles, SignedInUser? signedIn})
    : _user = signedIn {
    profiles?.onAccountDeleted = () => _set(null);
  }

  final FakeProfileRepository? profiles;
  final _changes = StreamController<AuthChange>.broadcast();
  SignedInUser? _user;
  String password = testPassword;

  /// When true, sign-up needs an email confirmation (no session yet).
  bool confirmEmail = false;
  final List<String> resetEmails = [];

  void _set(SignedInUser? user, {bool passwordRecovery = false}) {
    _user = user;
    _changes.add(AuthChange(user, passwordRecovery: passwordRecovery));
  }

  @override
  SignedInUser? get currentUser => _user;

  @override
  Stream<AuthChange> get changes => _changes.stream;

  @override
  Future<void> signIn({required String email, required String password}) async {
    if (password != this.password) {
      throw const AuthFailure('Wrong email or password.');
    }
    _set(SignedInUser(id: testUserId, email: email.trim()));
  }

  @override
  Future<bool> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    profiles?.profiles[testUserId] = Profile(
      id: testUserId,
      displayName: displayName.trim(),
    );
    if (confirmEmail) return false;
    _set(SignedInUser(id: testUserId, email: email.trim()));
    return true;
  }

  @override
  Future<void> signOut() async => _set(null);

  @override
  Future<void> sendPasswordReset(String email) async => resetEmails.add(email);

  @override
  Future<void> updatePassword(String newPassword) async =>
      password = newPassword;

  /// Acts as if the user opened a password reset link from their email.
  void openResetLink() => _set(
    _user ?? const SignedInUser(id: testUserId, email: 'hamza@example.com'),
    passwordRecovery: true,
  );
}

/// Remembers the welcome screen in memory. Done by default, so most tests
/// start on the tabs.
class FakeOnboardingStore implements OnboardingStore {
  FakeOnboardingStore({this.isDone = true});

  @override
  bool isDone;

  @override
  Future<void> markDone() async => isDone = true;
}

/// The whole app, with fakes instead of Supabase and the GPS.
Widget buildTestApp({
  OnboardingStore? onboarding,
  CategoryRepository? categories,
  PoiRepository? pois,
  LocationService? location,
  AuthRepository? auth,
  ProfileRepository? profiles,
  PostRepository? posts,
  ReportRepository? reports,
  PhotoPicker? photoPicker,
}) {
  final profileRepository = profiles ?? FakeProfileRepository();
  return MultiProvider(
    providers: [
      Provider<OnboardingStore>.value(
        value: onboarding ?? FakeOnboardingStore(),
      ),
      Provider<AuthRepository>.value(
        value:
            auth ??
            FakeAuthRepository(
              profiles: profileRepository is FakeProfileRepository
                  ? profileRepository
                  : null,
            ),
      ),
      Provider<ProfileRepository>.value(value: profileRepository),
      Provider<CategoryRepository>.value(
        value: categories ?? FakeCategoryRepository(),
      ),
      Provider<PoiRepository>.value(value: pois ?? FakePoiRepository()),
      Provider<LocationService>.value(value: location ?? FakeLocationService()),
      Provider<PostRepository>.value(value: posts ?? FakePostRepository()),
      Provider<ReportRepository>.value(
        value: reports ?? FakeReportRepository(),
      ),
      Provider<PhotoPicker>.value(value: photoPicker ?? FakePhotoPicker()),
      // The Google map needs a real phone, so the tests show which place
      // the map would be showing instead.
      Provider<ExploreMapBuilder>.value(
        value: (explore, _, _) => Center(
          child: Text('Map: ${explore.selectedPoi?.name ?? 'no place'}'),
        ),
      ),
    ],
    child: const SnapmapApp(),
  );
}

/// Makes the test screen the size of a phone (360 x 800).
void usePhoneScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}
