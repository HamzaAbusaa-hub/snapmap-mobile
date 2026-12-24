import 'package:flutter/foundation.dart';

import '../data/category_repository.dart';
import '../data/poi_repository.dart';
import '../models/geo_point.dart';
import '../models/nearby_poi.dart';
import '../models/poi_category.dart';
import '../services/location_service.dart';
import 'app_events.dart';

/// The state of the Explore tab: where we search, the filters, and the places
/// found. The screen listens to it and redraws when it changes.
class ExploreController extends ChangeNotifier {
  ExploreController({
    required CategoryRepository categories,
    required PoiRepository pois,
    required LocationService location,
    this._events,
  }) : _categoryRepository = categories,
       _poiRepository = pois,
       _locationService = location {
    // Search again when someone adds a place or photos.
    _events?.addListener(_onPlacesChanged);
  }

  /// Where we search when the phone's location is not available
  /// (downtown Amman).
  static const defaultCenter = GeoPoint(31.9516, 35.9239);

  /// Radius choices from the SRS, in kilometres.
  static const radiusOptionsKm = [1, 5, 10, 25];

  /// How many places are loaded at a time (SRS: pages of 20).
  static const pageSize = 20;

  final CategoryRepository _categoryRepository;
  final PoiRepository _poiRepository;
  final LocationService _locationService;
  final AppEvents? _events;

  GeoPoint _center = defaultCenter;
  bool _hasUserLocation = false;
  bool _locating = false;
  LocationProblem? _locationProblem;
  bool _waitingForSettings = false;

  List<PoiCategory> _categories = const [];
  bool _categoriesFailed = false;
  final Set<int> _selectedCategoryIds = {};

  int _radiusKm = 10;
  PoiSort _sort = PoiSort.nearest;
  String _search = '';

  List<NearbyPoi> _pois = const [];
  bool _loading = false;
  bool _loadingMore = false;
  bool _failed = false;
  bool _loadMoreFailed = false;
  bool _hasMore = false;
  String? _selectedPoiId;

  /// Goes up with every new search, so a slow old answer can't replace the
  /// answer to a newer search.
  int _searchId = 0;
  bool _disposed = false;

  GeoPoint get center => _center;
  bool get hasUserLocation => _hasUserLocation;
  bool get isLocating => _locating;

  /// Why we are not using the phone's location, or null when we are.
  LocationProblem? get locationProblem =>
      _hasUserLocation ? null : _locationProblem;

  List<PoiCategory> get categories => _categories;
  bool get categoriesFailed => _categoriesFailed;
  bool isCategorySelected(int id) => _selectedCategoryIds.contains(id);

  int get radiusKm => _radiusKm;
  PoiSort get sort => _sort;

  /// The text the user searches for in place names ('' = no search).
  String get search => _search;

  List<NearbyPoi> get pois => _pois;
  bool get isLoading => _loading;
  bool get isLoadingMore => _loadingMore;
  bool get failed => _failed;
  bool get loadMoreFailed => _loadMoreFailed;
  bool get hasMore => _hasMore;

  /// The place highlighted on the map and in the list, if any.
  String? get selectedPoiId => _selectedPoiId;
  NearbyPoi? get selectedPoi {
    for (final poi in _pois) {
      if (poi.id == _selectedPoiId) return poi;
    }
    return null;
  }

  /// Highlights [poi] on the map and in the list; null clears it.
  void selectPoi(NearbyPoi? poi) {
    if (poi?.id == _selectedPoiId) return;
    _selectedPoiId = poi?.id;
    _notify();
  }

  /// Loads the categories and the phone's location, then the places.
  /// It does not show the permission dialog itself: the welcome screen asks
  /// on the first launch, and the location banner asks when tapped.
  Future<void> start() async {
    await Future.wait([_loadCategories(), _locate(askPermission: false)]);
    await refresh();
  }

  /// Searches again from the first page with the current filters.
  Future<void> refresh() async {
    final searchId = ++_searchId;
    _loading = true;
    _loadingMore = false;
    _failed = false;
    _loadMoreFailed = false;
    _notify();
    try {
      final page = await _poiRepository.fetchNearby(_query(offset: 0));
      if (searchId != _searchId) return; // A newer search has started.
      _pois = page;
      _hasMore = page.length == pageSize;
    } catch (error, stackTrace) {
      if (searchId != _searchId) return;
      debugPrint('Could not load nearby places: $error\n$stackTrace');
      _failed = true; // Keep showing the places we already have.
    }
    _loading = false;
    _notify();
  }

  /// Loads the next page of places and adds it to the list.
  Future<void> loadMore() async {
    if (_loading || _loadingMore || !_hasMore) return;
    final searchId = _searchId;
    _loadingMore = true;
    _loadMoreFailed = false;
    _notify();
    try {
      final page = await _poiRepository.fetchNearby(
        _query(offset: _pois.length),
      );
      if (searchId != _searchId) return;
      _pois = [..._pois, ...page];
      _hasMore = page.length == pageSize;
    } catch (error, stackTrace) {
      if (searchId != _searchId) return;
      debugPrint('Could not load more places: $error\n$stackTrace');
      _loadMoreFailed = true;
    }
    _loadingMore = false;
    _notify();
  }

  /// Selects or unselects a category chip, then searches again.
  Future<void> toggleCategory(int id) {
    if (!_selectedCategoryIds.remove(id)) _selectedCategoryIds.add(id);
    return refresh();
  }

  Future<void> setRadiusKm(int km) async {
    if (km == _radiusKm) return;
    _radiusKm = km;
    await refresh();
  }

  Future<void> setSort(PoiSort sort) async {
    if (sort == _sort) return;
    _sort = sort;
    await refresh();
  }

  /// Searches place names (SRS: search POIs by name).
  Future<void> setSearch(String text) async {
    final search = text.trim();
    if (search == _search) return;
    _search = search;
    await refresh();
  }

  void _onPlacesChanged() {
    refresh();
  }

  /// Tries again after a network error.
  Future<void> retry() async {
    if (_categoriesFailed) await _loadCategories();
    await refresh();
  }

  /// Called when the user taps the button on the location banner.
  Future<void> useMyLocation() async {
    final problem = _locationProblem;
    if (problem != null && problem.needsSettings) {
      // Only the phone's settings can fix this. We check again when the
      // user comes back to the app (see onAppResumed).
      _waitingForSettings = true;
      await _locationService.openSettingsFor(problem);
      return;
    }
    await _locateAndSearch(askPermission: true);
  }

  /// Called when the app comes back to the screen.
  Future<void> onAppResumed() async {
    if (!_waitingForSettings) return;
    _waitingForSettings = false;
    await _locateAndSearch(askPermission: false);
  }

  Future<void> _locateAndSearch({required bool askPermission}) async {
    await _locate(askPermission: askPermission);
    if (_hasUserLocation) await refresh();
  }

  Future<void> _locate({required bool askPermission}) async {
    _locating = true;
    _notify();
    LocationResult result;
    try {
      result = await _locationService.currentLocation(
        askPermission: askPermission,
      );
    } catch (error, stackTrace) {
      debugPrint('Could not get the location: $error\n$stackTrace');
      result = const LocationResult.failed(LocationProblem.unavailable);
    }
    final position = result.position;
    if (position != null) {
      _center = position;
      _hasUserLocation = true;
      _locationProblem = null;
    } else {
      _locationProblem = result.problem;
    }
    _locating = false;
    _notify();
  }

  Future<void> _loadCategories() async {
    try {
      _categories = await _categoryRepository.fetchAll();
      _categoriesFailed = false;
    } catch (error, stackTrace) {
      debugPrint('Could not load categories: $error\n$stackTrace');
      _categoriesFailed = true;
    }
    _notify();
  }

  NearbyQuery _query({required int offset}) => NearbyQuery(
    center: _center,
    radiusMeters: _radiusKm * 1000,
    categoryIds: Set.unmodifiable(_selectedCategoryIds),
    search: _search.isEmpty ? null : _search,
    sort: _sort,
    limit: pageSize,
    offset: offset,
  );

  /// Redraws the screen, unless the screen is already gone.
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _events?.removeListener(_onPlacesChanged);
    super.dispose();
  }
}
