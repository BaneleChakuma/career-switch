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
      );

  /// Checks raw values and turns them into an [Env], or throws an
  /// [EnvException] that says exactly what to fix.
  factory Env.parse({
    required String environment,
    required String supabaseUrl,
    required String supabasePublishableKey,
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

    return Env._(
      environment: env,
      supabaseUrl: supabaseUrl,
      supabasePublishableKey: supabasePublishableKey,
    );
  }

  final AppEnvironment environment;
  final String supabaseUrl;
  final String supabasePublishableKey;

  bool get isProd => environment == AppEnvironment.prod;

  // Leaves the key out so it never ends up in logs or crash reports.
  @override
  String toString() => 'Env(${environment.name}, $supabaseUrl)';
}
