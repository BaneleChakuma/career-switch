import 'routes.dart';

/// Where the router sends someone instead of [path], or null to let them
/// through. Pure Dart, so the rules are unit tested on their own.
///
/// - Signed in: Log in, Sign up and Verify have nothing to offer, so they
///   go to Home. (A deep link or Back after signing in can land there.)
/// - Verify with no email waiting for a code (the app was restarted, say):
///   back to Sign up to start again.
String? authRedirect({
  required String path,
  required bool signedIn,
  required bool hasPendingEmail,
}) {
  const authOnly = {Routes.signIn, Routes.signUp, Routes.verifyEmail};
  if (signedIn && authOnly.contains(path)) return Routes.home;
  if (path == Routes.verifyEmail && !hasPendingEmail) return Routes.signUp;
  return null;
}
