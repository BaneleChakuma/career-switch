import 'package:career_switch/router/auth_redirect.dart';
import 'package:career_switch/router/routes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? redirect(
    String path, {
    bool signedIn = false,
    bool pending = false,
  }) =>
      authRedirect(path: path, signedIn: signedIn, hasPendingEmail: pending);

  test('signed-in people skip Log in, Sign up and Verify', () {
    for (final path in [Routes.signIn, Routes.signUp, Routes.verifyEmail]) {
      expect(
        redirect(path, signedIn: true, pending: true),
        Routes.home,
        reason: path,
      );
    }
  });

  test('signed-out people can open Log in and Sign up', () {
    expect(redirect(Routes.signIn), isNull);
    expect(redirect(Routes.signUp), isNull);
  });

  test('Verify needs an email waiting for its code', () {
    expect(redirect(Routes.verifyEmail), Routes.signUp);
    expect(redirect(Routes.verifyEmail, pending: true), isNull);
  });

  test('every other screen is open to everyone, for now', () {
    // Guest mode (#24) decides which screens need an account.
    for (final path in [Routes.welcome, Routes.matches, Routes.home]) {
      expect(redirect(path), isNull, reason: path);
      expect(redirect(path, signedIn: true), isNull, reason: path);
    }
  });
}
