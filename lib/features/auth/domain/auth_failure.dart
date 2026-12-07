/// Why signing up, logging in or verifying didn't work, in words a person
/// can act on.
///
/// Pure Dart: the data layer turns Supabase's `AuthException` into one of
/// these, so screens never see Supabase types or raw server messages
/// (which are in English developer-speak and can change).
enum AuthFailure {
  /// Wrong email or password. One message for both on purpose: saying
  /// "no account with this email" would tell anyone which emails are here.
  wrongEmailOrPassword(
    'That email and password don\'t match. Check them and try again.',
  ),
  emailNotConfirmed(
    'Confirm your email first: enter the code we sent you, or send a new one.',
  ),
  emailInUse(
    'There\'s already an account with this email. Log in instead.',
  ),
  invalidEmail('Check your email: it should look like you@example.com.'),
  weakPassword(
    'Choose a stronger password: at least 8 characters, and not a common one.',
  ),
  samePassword(
    'That\'s your current password. Choose a new one.',
  ),
  codeWrongOrExpired(
    'That code is wrong or has expired. Check the email or send a new code.',
  ),
  tooManyAttempts(
    'Too many tries for now. Wait a few minutes and try again.',
  ),
  googleFailed(
    'Google sign-in didn\'t work. Try again, or log in with your email.',
  ),
  offline(
    'We couldn\'t reach the server. Check your connection and try again.',
  ),
  unknown('Something went wrong on our side. Please try again.');

  const AuthFailure(this.message);

  /// For a retryable error, which gotrue raises both when there's no
  /// network and when the server answers 500 or more (Supabase failing to
  /// send an email, say). Only no answer at all means offline; blaming the
  /// connection for a server error sends people to check the wrong thing.
  static AuthFailure forRetryable(String? statusCode) =>
      statusCode == null ? offline : unknown;

  /// What to show the person.
  final String message;

  /// The reason for a Supabase Auth error [code], such as
  /// `invalid_credentials`. See
  /// https://supabase.com/docs/guides/auth/debugging/error-codes
  static AuthFailure fromCode(String? code) => switch (code) {
        'invalid_credentials' => wrongEmailOrPassword,
        'email_not_confirmed' => emailNotConfirmed,
        'user_already_exists' || 'email_exists' => emailInUse,
        'email_address_invalid' => invalidEmail,
        'weak_password' => weakPassword,
        'same_password' => samePassword,
        'otp_expired' => codeWrongOrExpired,
        'over_email_send_rate_limit' ||
        'over_request_rate_limit' =>
          tooManyAttempts,
        _ => unknown,
      };
}

/// Thrown by an `AuthRepository` when an auth call fails.
class AuthFailureException implements Exception {
  const AuthFailureException(this.failure);

  final AuthFailure failure;

  @override
  String toString() => 'AuthFailureException(${failure.name})';
}
