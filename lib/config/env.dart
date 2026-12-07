/// Which backend the app talks to. Testing never touches real users' data
/// because dev and prod are separate Supabase projects.
enum AppEnvironment { dev, prod }

/// Thrown when the build was started without the config it needs.
class EnvException implements Exception {
  const EnvException(this.message);

  final String message;

  @override
  String toString() => 'EnvException: $message';
}

/// Build-time configuration.
///
/// Values come from `--dart-define-from-file=env/dev.json` (or
/// `env/prod.json`). Those files are git-ignored; `env/example.json` shows
/// the shape. Pure Dart, so it is unit tested without Flutter.
class Env {
  const Env._({
    required this.environment,
    required this.supabaseUrl,
    required this.supabasePublishableKey,
    required this.sentryDsn,
    required this.posthogKey,
    required this.posthogHost,
    required this.googleWebClientId,
  });

  /// Reads the values compiled into this build.
  ///
  /// `String.fromEnvironment` only works as a `const`, which is why the
  /// reading happens here and the checking happens in [parse].
  factory Env.fromBuild() => Env.parse(
        environment: const String.fromEnvironment('ENV', defaultValue: 'dev'),
        supabaseUrl: const String.fromEnvironment('SUPABASE_URL'),
        supabasePublishableKey: const String.fromEnvironment(
          'SUPABASE_PUBLISHABLE_KEY',
        ),
        sentryDsn: const String.fromEnvironment('SENTRY_DSN'),
        posthogKey: const String.fromEnvironment('POSTHOG_KEY'),
        posthogHost: const String.fromEnvironment('POSTHOG_HOST'),
        googleWebClientId: const String.fromEnvironment(
          'GOOGLE_WEB_CLIENT_ID',
        ),
      );

  /// Checks raw values and turns them into an [Env], or throws an
  /// [EnvException] that says exactly what to fix.
  factory Env.parse({
    required String environment,
    required String supabaseUrl,
    required String supabasePublishableKey,
    String sentryDsn = '',
    String posthogKey = '',
    String posthogHost = '',
    String googleWebClientId = '',
  }) {
    final env = AppEnvironment.values.asNameMap()[environment];
    if (env == null) {
      throw EnvException(
        'ENV must be one of: '
        '${AppEnvironment.values.map((e) => e.name).join(', ')} '
        '(got "$environment").',
      );
    }

    final missing = [
      if (supabaseUrl.isEmpty) 'SUPABASE_URL',
      if (supabasePublishableKey.isEmpty) 'SUPABASE_PUBLISHABLE_KEY',
    ];
    if (missing.isNotEmpty) {
      throw EnvException(
        'Missing ${missing.join(' and ')}. Run with '
        '--dart-define-from-file=env/${env.name}.json '
        '(copy env/example.json to create it).',
      );
    }

    if (!supabaseUrl.startsWith('https://')) {
      throw const EnvException('SUPABASE_URL must start with https://.');
    }

    // A secret key bypasses row-level security, so it must never ship in
    // an app. Catch the copy-paste mistake early.
    if (supabasePublishableKey.startsWith('sb_secret_')) {
      throw const EnvException(
        'SUPABASE_PUBLISHABLE_KEY is a secret key. Use the publishable '
        'key (sb_publishable_...) from the Supabase dashboard.',
      );
    }

    // Optional: without them, crash reports and analytics are simply off.
    if (sentryDsn.isNotEmpty && !sentryDsn.startsWith('https://')) {
      throw const EnvException('SENTRY_DSN must start with https://.');
    }
    if (posthogKey.isNotEmpty && !posthogKey.startsWith('phc_')) {
      throw const EnvException(
        'POSTHOG_KEY must be the project key (phc_...), never a personal '
        'API key (phx_...).',
      );
    }

    // The client *ID* is public; the client *secret* (GOCSPX-...) lives
    // only in Supabase and must never ship in an app.
    if (googleWebClientId.isNotEmpty &&
        !googleWebClientId.endsWith('.apps.googleusercontent.com')) {
      throw const EnvException(
        'GOOGLE_WEB_CLIENT_ID must be the web client ID '
        '(...apps.googleusercontent.com), never the client secret.',
      );
    }

    return Env._(
      environment: env,
      supabaseUrl: supabaseUrl,
      supabasePublishableKey: supabasePublishableKey,
      sentryDsn: sentryDsn,
      posthogKey: posthogKey,
      // The project is in PostHog's EU region.
      posthogHost: posthogHost.isEmpty ? defaultPosthogHost : posthogHost,
      googleWebClientId: googleWebClientId,
    );
  }

  final AppEnvironment environment;
  final String supabaseUrl;
  final String supabasePublishableKey;

  /// Crash reports (#20). Empty turns Sentry off.
  final String sentryDsn;

  /// Analytics (#19): the public project key. Empty turns PostHog off.
  final String posthogKey;
  final String posthogHost;

  /// Google sign-in (#22): the *web* OAuth client ID from Google Cloud,
  /// which Supabase also uses to check the token. Empty hides the button.
  final String googleWebClientId;

  bool get hasGoogleSignIn => googleWebClientId.isNotEmpty;

  static const String defaultPosthogHost = 'https://eu.i.posthog.com';

  bool get isProd => environment == AppEnvironment.prod;

  // Leaves the key out so it never ends up in logs or crash reports.
  @override
  String toString() => 'Env(${environment.name}, $supabaseUrl)';
}
