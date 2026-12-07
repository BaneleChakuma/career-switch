import 'package:career_switch/router/auth_redirect.dart';
import 'package:career_switch/router/routes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? redirect(
    String path, {
    bool signedIn = false,
    bool pending = false,
    bool resetPending = false,
  }) =>
      authRedirect(
        path: path,
        signedIn: signedIn,
        hasPendingEmail: pending,
        hasPendingResetEmail: resetPending,
      );

  test('signed-in people skip Log in, Sign up and Verify', () {
    for (final path in [
      Routes.signIn,
      Routes.signUp,
      Routes.verifyEmail,
      Routes.forgotPassword,
    ]) {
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

  group('forgot password (#118)', () {
    test('Reset needs an email waiting for its code', () {
      expect(redirect(Routes.resetPassword), Routes.forgotPassword);
      expect(redirect(Routes.resetPassword, resetPending: true), isNull);
    });

    test('Reset stays open once the code has signed in', () {
      // The code signs in before the new password is saved; sending them
      // to Home then would lose the error if saving fails.
      expect(
        redirect(Routes.resetPassword, signedIn: true, resetPending: true),
        isNull,
      );
    });
  });
}
