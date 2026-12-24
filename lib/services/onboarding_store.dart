import 'package:shared_preferences/shared_preferences.dart';

/// Remembers whether the welcome screen was already shown on this phone.
/// The app uses this interface so tests can keep it in memory.
abstract interface class OnboardingStore {
  bool get isDone;
  Future<void> markDone();
}

/// [OnboardingStore] kept in the phone's shared preferences.
class PrefsOnboardingStore implements OnboardingStore {
  PrefsOnboardingStore(this._prefs);

  static const key = 'onboarding_done';

  final SharedPreferencesWithCache _prefs;

  /// Opens the preferences. Only [key] is read, so start-up stays fast.
  static Future<PrefsOnboardingStore> open() async {
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(allowList: {key}),
    );
    return PrefsOnboardingStore(prefs);
  }

  @override
  bool get isDone => _prefs.getBool(key) ?? false;

  @override
  Future<void> markDone() => _prefs.setBool(key, true);
}
