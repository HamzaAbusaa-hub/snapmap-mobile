import 'package:geolocator/geolocator.dart';

import '../models/geo_point.dart';

/// Why the app can't use the phone's location.
enum LocationProblem {
  /// Location (GPS) is turned off in the phone's settings.
  serviceDisabled(needsSettings: true),

  /// The user said no. The app can ask again.
  denied(needsSettings: false),

  /// The user said no and "don't ask again". Only the app's settings can
  /// change it now.
  deniedForever(needsSettings: true),

  /// The phone could not find a position in time.
  unavailable(needsSettings: false);

  const LocationProblem({required this.needsSettings});

  /// True when only the phone's settings can fix the problem.
  final bool needsSettings;
}

/// Either the phone's position or the reason we don't have it.
class LocationResult {
  const LocationResult.found(GeoPoint this.position) : problem = null;
  const LocationResult.failed(LocationProblem this.problem) : position = null;

  final GeoPoint? position;
  final LocationProblem? problem;
}

/// Gets the phone's location. The app uses this interface so tests can use a
/// fake GPS.
abstract interface class LocationService {
  /// Finds where the phone is. When [askPermission] is true and the user
  /// hasn't answered yet, Android's permission dialog is shown first.
  Future<LocationResult> currentLocation({bool askPermission = true});

  /// Opens the phone's settings screen that can fix [problem].
  Future<void> openSettingsFor(LocationProblem problem);
}

/// [LocationService] that uses the geolocator plugin (GPS and network
/// location through Google Play services).
class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  @override
  Future<LocationResult> currentLocation({bool askPermission = true}) async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied && askPermission) {
      permission = await Geolocator.requestPermission();
    }
    final problem = switch (permission) {
      LocationPermission.whileInUse || LocationPermission.always => null,
      LocationPermission.deniedForever => LocationProblem.deniedForever,
      LocationPermission.denied ||
      LocationPermission.unableToDetermine => LocationProblem.denied,
    };
    if (problem != null) return LocationResult.failed(problem);

    if (!await Geolocator.isLocationServiceEnabled()) {
      return const LocationResult.failed(LocationProblem.serviceDisabled);
    }

    try {
      // Medium accuracy (about 100 m) is enough for a 1-25 km search and
      // finds a position faster while using less battery.
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return LocationResult.found(
        GeoPoint(position.latitude, position.longitude),
      );
    } on LocationServiceDisabledException {
      return const LocationResult.failed(LocationProblem.serviceDisabled);
    } on PermissionDeniedException {
      return const LocationResult.failed(LocationProblem.denied);
    } on Exception {
      // No position in time: use the last one Android remembers, if any.
      final last = await _lastKnownPosition();
      return last != null
          ? LocationResult.found(last)
          : const LocationResult.failed(LocationProblem.unavailable);
    }
  }

  Future<GeoPoint?> _lastKnownPosition() async {
    try {
      final position = await Geolocator.getLastKnownPosition();
      if (position == null) return null;
      return GeoPoint(position.latitude, position.longitude);
    } on Exception {
      return null;
    }
  }

  @override
  Future<void> openSettingsFor(LocationProblem problem) async {
    if (problem == LocationProblem.serviceDisabled) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }
}
