import 'package:career_switch/features/auth/domain/auth_failure.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuthFailure.fromCode', () {
    test('a wrong email or password is one message, so it never says which',
        () {
      // Saying "no account with this email" would tell anyone which
      // emails have accounts here.
      expect(
        AuthFailure.fromCode('invalid_credentials'),
        AuthFailure.wrongEmailOrPassword,
      );
    });

    test('maps the codes Supabase Auth sends to a reason', () {
      expect(
        AuthFailure.fromCode('email_not_confirmed'),
        AuthFailure.emailNotConfirmed,
      );
      expect(
        AuthFailure.fromCode('user_already_exists'),
        AuthFailure.emailInUse,
      );
      expect(AuthFailure.fromCode('email_exists'), AuthFailure.emailInUse);
      expect(AuthFailure.fromCode('weak_password'), AuthFailure.weakPassword);
      expect(
        AuthFailure.fromCode('otp_expired'),
        AuthFailure.codeWrongOrExpired,
      );
      expect(
        AuthFailure.fromCode('over_email_send_rate_limit'),
        AuthFailure.tooManyAttempts,
      );
      expect(
        AuthFailure.fromCode('over_request_rate_limit'),
        AuthFailure.tooManyAttempts,
      );
      expect(
        AuthFailure.fromCode('email_address_invalid'),
        AuthFailure.invalidEmail,
      );
    });

    test('reusing the old password is its own reason (#118)', () {
      expect(AuthFailure.fromCode('same_password'), AuthFailure.samePassword);
    });

    test('a retryable error is offline only when the server never answered',
        () {
      // gotrue raises AuthRetryableFetchException both for no network and
      // for a 5xx answer, such as "Error sending recovery email".
      expect(AuthFailure.forRetryable(null), AuthFailure.offline);
      expect(AuthFailure.forRetryable('500'), AuthFailure.unknown);
      expect(AuthFailure.forRetryable('503'), AuthFailure.unknown);
    });

    test('an unknown or missing code is a general failure, not a crash', () {
      expect(AuthFailure.fromCode('something_new'), AuthFailure.unknown);
      expect(AuthFailure.fromCode(null), AuthFailure.unknown);
    });
  });

  test('every reason has a helpful message that says what to do next', () {
    for (final failure in AuthFailure.values) {
      expect(failure.message, isNotEmpty, reason: failure.name);
      expect(failure.message, endsWith('.'), reason: failure.name);
    }
  });

  test('AuthFailureException carries its reason and message', () {
    const error = AuthFailureException(AuthFailure.offline);
    expect(error.failure, AuthFailure.offline);
    expect(error.toString(), contains('offline'));
  });
}
