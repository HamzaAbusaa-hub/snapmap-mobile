/// Form checks shared by the sign-in, sign-up and profile screens. Each one
/// returns an error message, or null when the value is fine.
library;

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Enter your email';
  if (!_emailPattern.hasMatch(email)) return 'Enter a valid email';
  return null;
}

String? validateNewPassword(String? value) {
  if ((value ?? '').length < 8) return 'Use at least 8 characters';
  return null;
}

/// Same rule as the profiles table: 2 to 40 characters.
String? validateDisplayName(String? value) {
  final name = value?.trim() ?? '';
  if (name.length < 2 || name.length > 40) return 'Use 2 to 40 characters';
  return null;
}
