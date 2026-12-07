/// Checks for the log-in, sign-up and verify-email forms.
///
/// Pure Dart, so they're unit tested without Flutter. Each returns the
/// message to show under the field, or null when the value is fine, which
/// is the shape a `TextFormField.validator` wants.
///
/// These only catch typing mistakes early. Supabase Auth is still the one
/// that decides: it checks the email and password again on the server.
library;

/// Minimum password length. Matches `password_min_length` on Supabase
/// (supabase/config.jsonc and the hosted projects).
const int minPasswordLength = 8;

/// Digits in the email verification code (`otp_length` on Supabase).
const int codeLength = 6;

// Deliberately loose: something@something.something with no spaces. A
// strict pattern rejects real addresses; the confirmation code is the real
// check that the email works.
final RegExp _emailShape = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
final RegExp _sixDigits = RegExp('^[0-9]{$codeLength}\$');

/// [label] is the field's label, such as "First name".
String? validateName(String? value, String label) {
  if (value == null || value.trim().isEmpty) {
    return 'Enter your ${label.toLowerCase()}.';
  }
  return null;
}

String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Enter your email.';
  if (!_emailShape.hasMatch(email)) {
    return 'Check your email: it should look like you@example.com.';
  }
  return null;
}

/// For choosing a password at sign-up.
String? validateNewPassword(String? value) {
  if (value == null || value.isEmpty) return 'Enter a password.';
  if (value.length < minPasswordLength) {
    return 'Use at least $minPasswordLength characters.';
  }
  return null;
}

/// For logging in. Only checks it isn't empty: the server knows whether
/// it's right, and a length rule here could lock out an older account.
String? validateExistingPassword(String? value) {
  if (value == null || value.isEmpty) return 'Enter your password.';
  return null;
}

String? validateCode(String? value) {
  final code = value?.trim() ?? '';
  if (code.isEmpty) return 'Enter the $codeLength-digit code from the email.';
  if (!_sixDigits.hasMatch(code)) return 'The code has $codeLength digits.';
  return null;
}

/// The form of an email that is sent to Supabase: no stray spaces from the
/// keyboard's autocomplete, and lower case so "You@" and "you@" match.
String normaliseEmail(String email) => email.trim().toLowerCase();
