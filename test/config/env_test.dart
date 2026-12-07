import 'package:career_switch/config/env.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const url = 'https://abc.supabase.co';
  const key = 'sb_publishable_test';

  group('Env.parse', () {
    test('reads a dev config', () {
      final env = Env.parse(
        environment: 'dev',
        supabaseUrl: url,
        supabasePublishableKey: key,
      );

      expect(env.environment, AppEnvironment.dev);
      expect(env.supabaseUrl, url);
      expect(env.supabasePublishableKey, key);
      expect(env.isProd, isFalse);
    });

    test('reads a prod config', () {
      final env = Env.parse(
        environment: 'prod',
        supabaseUrl: url,
        supabasePublishableKey: key,
      );

      expect(env.environment, AppEnvironment.prod);
      expect(env.isProd, isTrue);
    });

    test('rejects an unknown environment', () {
      expect(
        () => Env.parse(
          environment: 'staging',
          supabaseUrl: url,
          supabasePublishableKey: key,
        ),
        throwsA(
          isA<EnvException>().having(
            (e) => e.message,
            'message',
            contains('ENV must be one of: dev, prod'),
          ),
        ),
      );
    });

    test('names every missing value and how to fix it', () {
      expect(
        () => Env.parse(
          environment: 'dev',
          supabaseUrl: '',
          supabasePublishableKey: '',
        ),
        throwsA(
          isA<EnvException>().having(
            (e) => e.message,
            'message',
            allOf(
              contains('SUPABASE_URL'),
              contains('SUPABASE_PUBLISHABLE_KEY'),
              contains('--dart-define-from-file=env/dev.json'),
            ),
          ),
        ),
      );
    });

    test('rejects a URL that is not https', () {
      expect(
        () => Env.parse(
          environment: 'dev',
          supabaseUrl: 'http://abc.supabase.co',
          supabasePublishableKey: key,
        ),
        throwsA(isA<EnvException>()),
      );
    });

    test('rejects a secret key by mistake', () {
      expect(
        () => Env.parse(
          environment: 'dev',
          supabaseUrl: url,
          supabasePublishableKey: 'sb_secret_oops',
        ),
        throwsA(
          isA<EnvException>().having(
            (e) => e.message,
            'message',
            contains('secret key'),
          ),
        ),
      );
    });
  });

  group('crash reports and analytics (optional)', () {
    test('are off when not set, with PostHog on the EU host', () {
      final env = Env.parse(
        environment: 'dev',
        supabaseUrl: url,
        supabasePublishableKey: key,
      );
      expect(env.sentryDsn, isEmpty);
      expect(env.posthogKey, isEmpty);
      expect(env.posthogHost, 'https://eu.i.posthog.com');
    });

    test('are read when set', () {
      final env = Env.parse(
        environment: 'dev',
        supabaseUrl: url,
        supabasePublishableKey: key,
        sentryDsn: 'https://abc@o1.ingest.de.sentry.io/2',
        posthogKey: 'phc_test',
      );
      expect(env.sentryDsn, startsWith('https://'));
      expect(env.posthogKey, 'phc_test');
    });

    test('a personal PostHog API key is refused', () {
      expect(
        () => Env.parse(
          environment: 'dev',
          supabaseUrl: url,
          supabasePublishableKey: key,
          posthogKey: 'phx_secret',
        ),
        throwsA(isA<EnvException>()),
      );
    });

    test('a DSN that is not https is refused', () {
      expect(
        () => Env.parse(
          environment: 'dev',
          supabaseUrl: url,
          supabasePublishableKey: key,
          sentryDsn: 'http://abc@sentry.io/2',
        ),
        throwsA(isA<EnvException>()),
      );
    });
  });

  test('toString never prints the key', () {
    final env = Env.parse(
      environment: 'dev',
      supabaseUrl: url,
      supabasePublishableKey: key,
    );
    expect(env.toString(), isNot(contains(key)));
    expect(env.toString(), contains('dev'));
  });

  group('Google sign-in (#22, optional)', () {
    const clientId = '1234-abc.apps.googleusercontent.com';

    test('is off when the web client ID is not set', () {
      final env = Env.parse(
        environment: 'dev',
        supabaseUrl: url,
        supabasePublishableKey: key,
      );
      expect(env.googleWebClientId, isEmpty);
      expect(env.hasGoogleSignIn, isFalse);
    });

    test('is on with a web client ID', () {
      final env = Env.parse(
        environment: 'dev',
        supabaseUrl: url,
        supabasePublishableKey: key,
        googleWebClientId: clientId,
      );
      expect(env.googleWebClientId, clientId);
      expect(env.hasGoogleSignIn, isTrue);
    });

    test('rejects something that is not a Google client ID', () {
      // Easy to paste the client *secret* (GOCSPX-...) by mistake, and the
      // secret must never ship in an app.
      expect(
        () => Env.parse(
          environment: 'dev',
          supabaseUrl: url,
          supabasePublishableKey: key,
          googleWebClientId: 'GOCSPX-not-the-id',
        ),
        throwsA(isA<EnvException>()),
      );
    });
  });
}
