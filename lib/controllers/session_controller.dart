import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/auth_repository.dart';
import '../data/profile_repository.dart';

/// Who is signed in, for the whole app. Screens use it to decide what guests
/// see and what registered users see.
class SessionController extends ChangeNotifier {
  // Callers write `auth:` and `profiles:`; Dart fills the private fields.
  SessionController({required this._auth, required this._profiles});

  final AuthRepository _auth;
  final ProfileRepository _profiles;

  SignedInUser? _user;
  Profile? _profile;
  bool _passwordRecovery = false;
  StreamSubscription<AuthChange>? _subscription;
  bool _disposed = false;

  SignedInUser? get user => _user;
  bool get isSignedIn => _user != null;
  Profile? get profile => _profile;

  /// The name to show: the profile's display name, or the start of the email.
  String get displayName =>
      _profile?.displayName ?? _user?.email.split('@').first ?? '';

  /// True after the user opened a password reset link.
  bool get needsNewPassword => _passwordRecovery;

  /// Starts following sign-ins and sign-outs.
  void start() {
    _user = _auth.currentUser;
    if (_user != null) unawaited(reloadProfile());
    _subscription = _auth.changes.listen(_onAuthChange);
  }

  void _onAuthChange(AuthChange change) {
    final otherUser = change.user?.id != _user?.id;
    _user = change.user;
    if (change.passwordRecovery) _passwordRecovery = true;
    if (_user == null) {
      _profile = null;
      _passwordRecovery = false;
    } else if (otherUser) {
      unawaited(reloadProfile());
    }
    _notify();
  }

  /// Reads the signed-in user's profile again (after it was edited).
  Future<void> reloadProfile() async {
    final user = _user;
    if (user == null) return;
    try {
      final profile = await _profiles.fetchProfile(user.id);
      if (_user?.id == user.id) _profile = profile;
    } catch (error, stackTrace) {
      debugPrint('Could not load the profile: $error\n$stackTrace');
    }
    _notify();
  }

  /// Called after the new password was saved.
  void passwordUpdated() {
    _passwordRecovery = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription?.cancel();
    super.dispose();
  }
}
