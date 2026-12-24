import 'package:supabase_flutter/supabase_flutter.dart';

/// The link that brings the user back into the app from an email (password
/// reset). It must also be listed in Supabase under Authentication > URL
/// Configuration > Redirect URLs.
const authRedirectUrl = 'com.snapmap.snapmap://login-callback/';

/// The signed-in user, as the app sees it.
class SignedInUser {
  const SignedInUser({required this.id, required this.email});

  final String id;
  final String email;
}

/// A change of who is signed in. [passwordRecovery] is true when the user
/// opened a password reset link and should now choose a new password.
class AuthChange {
  const AuthChange(this.user, {this.passwordRecovery = false});

  final SignedInUser? user;
  final bool passwordRecovery;
}

/// A sign-in or sign-up problem, with a message we can show the user.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Accounts and sessions. The app uses this interface so tests can use a
/// fake instead of Supabase Auth.
abstract interface class AuthRepository {
  SignedInUser? get currentUser;
  Stream<AuthChange> get changes;

  Future<void> signIn({required String email, required String password});

  /// Creates an account. Returns true when the user is signed in right away,
  /// or false when they must confirm their email first.
  Future<bool> signUp({
    required String email,
    required String password,
    required String displayName,
  });

  Future<void> signOut();
  Future<void> sendPasswordReset(String email);
  Future<void> updatePassword(String newPassword);
}

/// [AuthRepository] that uses Supabase Auth (email and password).
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  GoTrueClient get _auth => _client.auth;

  @override
  SignedInUser? get currentUser => _toUser(_auth.currentUser);

  @override
  Stream<AuthChange> get changes => _auth.onAuthStateChange.map(
    (state) => AuthChange(
      _toUser(state.session?.user),
      passwordRecovery: state.event == AuthChangeEvent.passwordRecovery,
    ),
  );

  @override
  Future<void> signIn({required String email, required String password}) =>
      _run(
        () => _auth.signInWithPassword(email: email.trim(), password: password),
      );

  @override
  Future<bool> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    // The database trigger handle_new_user copies display_name into the
    // user's profile.
    final response = await _run(
      () => _auth.signUp(
        email: email.trim(),
        password: password,
        data: {'display_name': displayName.trim()},
        emailRedirectTo: authRedirectUrl,
      ),
    );
    return response.session != null;
  }

  @override
  Future<void> signOut() => _run(() => _auth.signOut());

  @override
  Future<void> sendPasswordReset(String email) => _run(
    () =>
        _auth.resetPasswordForEmail(email.trim(), redirectTo: authRedirectUrl),
  );

  @override
  Future<void> updatePassword(String newPassword) =>
      _run(() => _auth.updateUser(UserAttributes(password: newPassword)));

  static SignedInUser? _toUser(User? user) =>
      user == null ? null : SignedInUser(id: user.id, email: user.email ?? '');

  /// Runs a Supabase Auth call and turns its errors into clear messages.
  static Future<T> _run<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on AuthRetryableFetchException {
      throw const AuthFailure(_offline);
    } on AuthException catch (error) {
      throw AuthFailure(_messageFor(error));
    } on Exception {
      throw const AuthFailure(_offline);
    }
  }

  static const _offline =
      'Could not reach the server. Check your internet connection.';

  static String _messageFor(AuthException error) {
    return switch (error.code) {
      'invalid_credentials' => 'Wrong email or password.',
      'email_not_confirmed' => 'Please confirm your email first.',
      'user_already_exists' || 'email_exists' =>
        'An account with this email already exists. Try signing in.',
      'weak_password' => 'Please choose a stronger password.',
      'same_password' => 'The new password must be different.',
      'email_address_invalid' => 'This email address is not valid.',
      'over_email_send_rate_limit' || 'over_request_rate_limit' =>
        'Too many tries. Please wait a little and try again.',
      _ => error.message,
    };
  }
}
