import 'package:career_switch/features/auth/domain/account.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SignInMethod.fromProvider', () {
    test('reads the provider Supabase records for the account', () {
      expect(SignInMethod.fromProvider('email'), SignInMethod.email);
      expect(SignInMethod.fromProvider('google'), SignInMethod.google);
      expect(SignInMethod.fromProvider('github'), SignInMethod.github);
    });

    test('an unknown or missing provider counts as email', () {
      // Email is the only way to sign up until #22 and #117.
      expect(SignInMethod.fromProvider(null), SignInMethod.email);
      expect(SignInMethod.fromProvider('apple'), SignInMethod.email);
    });

    test('each has the label Profile shows', () {
      expect(SignInMethod.email.label, 'Email');
      expect(SignInMethod.google.label, 'Google');
      expect(SignInMethod.github.label, 'GitHub');
    });
  });

  group('Account', () {
    test('builds the name from the sign-up metadata', () {
      final account = Account.fromMetadata(
        email: 'you@example.com',
        provider: 'email',
        metadata: {'first_name': 'Banele', 'last_name': 'Chakuma'},
      );
      expect(account.displayName, 'Banele Chakuma');
      expect(account.email, 'you@example.com');
      expect(account.signInMethod, SignInMethod.email);
    });

    test('uses full_name or name when Google or GitHub sent those', () {
      expect(
        Account.fromMetadata(
          email: 'a@b.co',
          provider: 'google',
          metadata: {'full_name': 'Ada Lovelace'},
        ).displayName,
        'Ada Lovelace',
      );
      expect(
        Account.fromMetadata(
          email: 'a@b.co',
          provider: 'github',
          metadata: {'name': 'Grace Hopper'},
        ).displayName,
        'Grace Hopper',
      );
    });

    test('with no name at all, falls back to the email', () {
      final account = Account.fromMetadata(
        email: 'you@example.com',
        provider: 'email',
        metadata: {'first_name': '  ', 'last_name': 42},
      );
      expect(account.displayName, 'you@example.com');
    });

    test('initials for the avatar', () {
      expect(
        Account.fromMetadata(
          email: 'a@b.co',
          provider: 'email',
          metadata: {'first_name': 'banele', 'last_name': 'Chakuma'},
        ).initials,
        'BC',
      );
      expect(
        Account.fromMetadata(
          email: 'zoe@b.co',
          provider: 'email',
          metadata: null,
        ).initials,
        'Z',
      );
    });
  });

  group('every way in (#22)', () {
    test('an email account that later used Google shows both', () {
      // Supabase links Google to an existing account with the same email,
      // keeping `provider` as the first way in and adding to `providers`.
      final account = Account.fromMetadata(
        email: 'you@gmail.com',
        provider: 'email',
        providers: const ['email', 'google'],
        metadata: null,
      );
      expect(account.signInMethods, [SignInMethod.email, SignInMethod.google]);
      expect(account.signInMethodsLabel, 'Email and Google');
    });

    test('three ways in read naturally', () {
      final account = Account.fromMetadata(
        email: 'you@gmail.com',
        provider: 'google',
        providers: const ['google', 'github', 'email'],
        metadata: null,
      );
      expect(account.signInMethodsLabel, 'Email, Google and GitHub');
    });

    test('without providers, falls back to provider', () {
      final account = Account.fromMetadata(
        email: 'you@gmail.com',
        provider: 'google',
        metadata: null,
      );
      expect(account.signInMethodsLabel, 'Google');
    });
  });
}
