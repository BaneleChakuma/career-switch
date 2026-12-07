import 'package:career_switch/features/auth/domain/auth_validation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('validateName', () {
    test('needs something other than spaces', () {
      expect(validateName('', 'First name'), 'Enter your first name.');
      expect(validateName('   ', 'Last name'), 'Enter your last name.');
      expect(validateName(null, 'First name'), 'Enter your first name.');
    });

    test('accepts any real name, including accents and hyphens', () {
      expect(validateName('Banele', 'First name'), isNull);
      expect(validateName('Zoë-Marié', 'First name'), isNull);
      expect(validateName("O'Neill", 'Last name'), isNull);
    });
  });

  group('validateEmail', () {
    test('needs an email', () {
      expect(validateEmail(''), 'Enter your email.');
      expect(validateEmail(null), 'Enter your email.');
    });

    test('rejects text that is not an email', () {
      const message = 'Check your email: it should look like you@example.com.';
      expect(validateEmail('banele'), message);
      expect(validateEmail('banele@'), message);
      expect(validateEmail('@example.com'), message);
      expect(validateEmail('banele@example'), message);
      expect(validateEmail('two words@example.com'), message);
    });

    test('accepts a normal email, ignoring spaces around it', () {
      expect(validateEmail('you@example.com'), isNull);
      expect(validateEmail('  first.last+tag@mail.co.za '), isNull);
    });
  });

  group('validateNewPassword', () {
    test('needs at least 8 characters', () {
      expect(validateNewPassword(''), 'Enter a password.');
      expect(validateNewPassword(null), 'Enter a password.');
      expect(validateNewPassword('1234567'), 'Use at least 8 characters.');
      expect(validateNewPassword('12345678'), isNull);
    });
  });

  group('validateExistingPassword', () {
    test('only needs something, so old passwords still work', () {
      expect(validateExistingPassword(''), 'Enter your password.');
      expect(validateExistingPassword('short'), isNull);
    });
  });

  group('validateCode', () {
    test('needs exactly 6 digits', () {
      expect(validateCode(''), 'Enter the 6-digit code from the email.');
      expect(validateCode('12345'), 'The code has 6 digits.');
      expect(validateCode('1234567'), 'The code has 6 digits.');
      expect(validateCode('12a456'), 'The code has 6 digits.');
      expect(validateCode(' 123456 '), isNull);
    });
  });

  test('normaliseEmail trims and lower-cases', () {
    expect(normaliseEmail('  You@Example.COM '), 'you@example.com');
  });
}
