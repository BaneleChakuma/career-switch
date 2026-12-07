import 'package:career_switch/features/auth/domain/auth_failure.dart';
import 'package:career_switch/features/auth/presentation/auth_session.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/test_auth.dart';

void main() {
  late FakeAuthRepository repository;
  late int cleared;
  late AuthSession session;

  setUp(() {
    repository = FakeAuthRepository();
    cleared = 0;
    session = AuthSession(
      repository,
      clearLocalData: () async => cleared++,
    );
  });

  tearDown(() async {
    session.dispose();
    await repository.dispose();
  });

  test('starts signed out, or signed in when a session was saved', () {
    expect(session.isSignedIn, isFalse);

    final saved = AuthSession(FakeAuthRepository(signedInAs: 'a@b.co'));
    addTearDown(saved.dispose);
    expect(saved.isSignedIn, isTrue);
    expect(saved.email, 'a@b.co');
  });

  test('sign-up remembers the email to verify, normalised', () async {
    await session.signUp(
      firstName: 'Banele',
      lastName: 'Chakuma',
      email: '  You@Example.com ',
      password: 'longenough',
    );

    expect(session.pendingEmail, 'you@example.com');
    expect(session.isSignedIn, isFalse, reason: 'not until the code');
    expect(repository.calls, ['signUp you@example.com']);
  });

  test('the right code signs in and clears the pending email', () async {
    await session.signUp(
      firstName: 'A',
      lastName: 'B',
      email: 'you@example.com',
      password: 'longenough',
    );
    var notified = 0;
    session.addListener(() => notified++);

    await session.verifyCode(FakeAuthRepository.code);
    await pumpEventQueue();

    expect(session.isSignedIn, isTrue);
    expect(session.email, 'you@example.com');
    expect(session.pendingEmail, isNull);
    expect(notified, greaterThan(0));
  });

  test('a wrong code throws a helpful failure and stays signed out', () async {
    await session.signUp(
      firstName: 'A',
      lastName: 'B',
      email: 'you@example.com',
      password: 'longenough',
    );

    await expectLater(
      session.verifyCode('000000'),
      throwsA(
        isA<AuthFailureException>().having(
          (e) => e.failure,
          'failure',
          AuthFailure.codeWrongOrExpired,
        ),
      ),
    );
    expect(session.isSignedIn, isFalse);
    expect(session.pendingEmail, 'you@example.com', reason: 'can try again');
  });

  test('resend goes to the pending email', () async {
    await session.signUp(
      firstName: 'A',
      lastName: 'B',
      email: 'you@example.com',
      password: 'longenough',
    );

    await session.resendCode();

    expect(repository.calls.last, 'resend you@example.com');
  });

  test('logging in before confirming makes that email the one to verify',
      () async {
    repository.addAccount('new@example.com', 'longenough', confirmed: false);

    await expectLater(
      session.signIn(email: 'new@example.com', password: 'longenough'),
      throwsA(isA<AuthFailureException>()),
    );

    expect(session.pendingEmail, 'new@example.com');
  });

  test('a wrong password says so without saying which part was wrong',
      () async {
    repository.addAccount('you@example.com', 'rightpassword');

    await expectLater(
      session.signIn(email: 'you@example.com', password: 'wrongpassword'),
      throwsA(
        isA<AuthFailureException>().having(
          (e) => e.failure,
          'failure',
          AuthFailure.wrongEmailOrPassword,
        ),
      ),
    );
    expect(session.isSignedIn, isFalse);
  });

  test('signing out clears local personal data', () async {
    repository.addAccount('you@example.com', 'rightpassword');
    await session.signIn(email: 'you@example.com', password: 'rightpassword');
    await pumpEventQueue();
    expect(session.isSignedIn, isTrue);

    await session.signOut();
    await pumpEventQueue();

    expect(session.isSignedIn, isFalse);
    expect(cleared, 1);
  });

  test('a session that expires on its own does not delete local data',
      () async {
    // Only a deliberate sign-out clears the phone; an expired session
    // shouldn't throw away an unfinished quiz.
    repository.addAccount('you@example.com', 'rightpassword');
    await session.signIn(email: 'you@example.com', password: 'rightpassword');
    await pumpEventQueue();

    repository.expireSession();
    await pumpEventQueue();

    expect(session.isSignedIn, isFalse);
    expect(cleared, 0);
  });
}
