/// Every path in the app, in one place.
///
/// Pure Dart (no Flutter imports) so it can be unit tested on its own.
/// Screens never type a path string; they use these constants and helpers,
/// so renaming a route is a one-line change.
///
/// Paths are URL-style now so the web app (Sprint 13) gets readable,
/// deep-linkable URLs without a refactor.
class Routes {
  const Routes._();

  /// 01 Welcome.
  static const String welcome = '/';

  /// 02–03 Quiz questions. Use [quiz] to build a location.
  static const String quizPattern = '/quiz/:step';

  /// Region step, between the quiz and Top matches. Not a quiz question.
  static const String region = '/region';

  /// The region step opened from a "Change" link: it says Save and goes
  /// back to where it was opened from.
  static const String regionEdit = '/region?$editParam=true';

  /// 04 Top matches.
  static const String matches = '/matches';

  /// 05 Role overview. Use [role] to build a location.
  static const String rolePattern = '/roles/:slug';

  /// 06 Skills check.
  static const String skills = '/skills';

  /// 07 Learning plan.
  static const String plan = '/plan';

  /// 08 Home dashboard.
  static const String home = '/home';

  /// 09 Weekly check-in.
  static const String checkIn = '/check-in';

  /// Log in with email (#21). The path keeps its Sprint 1 name.
  static const String signIn = '/sign-in';

  /// Create an account ("Save your matches", #21).
  static const String signUp = '/sign-up';

  /// Enter the 6-digit code from the sign-up email (#21). The email is
  /// kept in the auth session, never in the URL.
  static const String verifyEmail = '/verify-email';

  /// Forgot password: enter your email for a reset code (#118).
  static const String forgotPassword = '/forgot-password';

  /// Enter the reset code and a new password (#118). The email is kept in
  /// the auth session, never in the URL.
  static const String resetPassword = '/reset-password';

  /// Profile: account, retake the quiz, privacy, log out (#119).
  static const String profile = '/profile';

  /// The privacy policy (#18).
  static const String privacy = '/privacy';

  /// Debug-only widget gallery (see `showWidgetGallery`).
  static const String gallery = '/gallery';

  /// Path parameter names, shared by the patterns and the router.
  static const String stepParam = 'step';
  static const String slugParam = 'slug';
  static const String editParam = 'edit';
  static const String resumedParam = 'resumed';

  /// The routes every build registers (the gallery is debug-only).
  static const List<String> all = [
    welcome,
    quizPattern,
    region,
    matches,
    rolePattern,
    skills,
    plan,
    home,
    checkIn,
    signIn,
    signUp,
    verifyEmail,
    forgotPassword,
    resetPassword,
    profile,
    privacy,
  ];

  /// Location of quiz question [step], counting from 1.
  static String quiz(int step) => '/quiz/$step';

  /// Question [step] opened by "Continue the quiz" (#121). Back from it
  /// goes to the previous question, not to Welcome.
  static String quizResumed(int step) => '/quiz/$step?$resumedParam=true';

  /// Location of the overview for the role with this [slug].
  static String role(String slug) => '/roles/$slug';
}
