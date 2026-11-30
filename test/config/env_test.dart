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

  test('toString never prints the key', () {
    final env = Env.parse(
      environment: 'dev',
      supabaseUrl: url,
      supabasePublishableKey: key,
    );
    expect(env.toString(), isNot(contains(key)));
    expect(env.toString(), contains('dev'));
  });
}
