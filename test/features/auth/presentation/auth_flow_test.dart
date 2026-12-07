import 'package:career_switch/app.dart';
import 'package:career_switch/features/auth/domain/auth_failure.dart';
import 'package:career_switch/features/auth/presentation/auth_session.dart';
import 'package:career_switch/features/auth/presentation/forgot_password_screen.dart';
import 'package:career_switch/features/auth/presentation/google_sign_in_section.dart';
import 'package:career_switch/features/auth/presentation/log_in_screen.dart';
import 'package:career_switch/features/auth/presentation/reset_password_screen.dart';
import 'package:career_switch/features/auth/presentation/sign_up_screen.dart';
import 'package:career_switch/features/auth/presentation/verify_email_screen.dart';
import 'package:career_switch/features/pay/data/pay_repository.dart';
import 'package:career_switch/features/pay/domain/region.dart';
import 'package:career_switch/features/pay/presentation/region_session.dart';
import 'package:career_switch/features/quiz/data/quiz_draft_store.dart';
import 'package:career_switch/features/quiz/presentation/quiz_session.dart';
import 'package:career_switch/router/routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:career_switch/widgets/labelled_field.dart';

import '../../../helpers/router.dart';
import '../../../helpers/test_auth.dart';
import '../../../helpers/test_pay.dart';
import '../../../helpers/test_privacy.dart';
import '../../../helpers/test_quiz.dart';
import '../../../helpers/test_results.dart';

const home = '08 Home dashboard';
const email = 'you@example.com';
const password = 'longenough';

late FakeAuthRepository auth;

Future<void> openApp(
  WidgetTester tester,
  String location, {
  double textScale = 1,
  RegionSession? regionSession,
  QuizSession? quizSession,
}) async {
  // Tall enough that every button is on screen without scrolling.
  tester.view.physicalSize = const Size(360, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  await tester.pumpWidget(
    CareerSwitchApp(
      // A new key each time, so a second openApp starts a fresh app
      // instead of keeping the first one's router.
      key: UniqueKey(),
      initialLocation: location,
      consentSession: decidedConsent(),
      quizSession: quizSession ?? QuizSession.ready(buildTestQuiz()),
      regionSession: regionSession ??
          RegionSession.ready(realPayCopy(), InMemoryRegionStore()),
      resultsContent: Future.value(realResultsContent()),
      authRepository: auth,
    ),
  );
  await tester.pumpAndSettle();
}

/// The text field under the label [label].
Finder field(String label) => find.descendant(
      of: find.ancestor(
        of: find.text(label),
        matching: find.byType(MergeSemantics),
      ),
      matching: find.byType(TextFormField),
    );

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

Future<void> type(WidgetTester tester, String label, String text) async {
  // Fields below the fold aren't built until scrolled to (ListView).
  await tester.scrollUntilVisible(
    field(label),
    100,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.enterText(field(label), text);
}

Future<void> fillSignUp(
  WidgetTester tester, {
  String password = password,
}) async {
  await type(tester, SignUpScreen.firstNameLabel, 'Banele');
  await type(tester, SignUpScreen.lastNameLabel, 'Chakuma');
  await type(tester, SignUpScreen.emailLabel, email);
  await type(tester, SignUpScreen.passwordLabel, password);
}

void main() {
  setUp(() => auth = FakeAuthRepository());
  tearDown(() => auth.dispose());

  group('Sign up', () {
    testWidgets('new email: create account, enter the code, signed in', (
      tester,
    ) async {
      await openApp(tester, Routes.signUp);

      await fillSignUp(tester);
      await tapText(tester, SignUpScreen.createLabel);

      expect(currentPath(tester), Routes.verifyEmail);
      expect(find.text(VerifyEmailScreen.intro(email)), findsOneWidget);
      expect(auth.lastSignUpNames, {
        'first_name': 'Banele',
        'last_name': 'Chakuma',
      });

      await tester.enterText(
        field(VerifyEmailScreen.codeLabel),
        FakeAuthRepository.code,
      );
      await tapText(tester, VerifyEmailScreen.verifyLabel);

      expect(find.text(home), findsWidgets);
      expect(auth.currentEmail, email);
    });

    testWidgets('empty or bad fields say what to fix, and nothing is sent', (
      tester,
    ) async {
      await openApp(tester, Routes.signUp);

      await tapText(tester, SignUpScreen.createLabel);
      expect(find.text('Enter your first name.'), findsOneWidget);
      expect(find.text('Enter your last name.'), findsOneWidget);
      expect(find.text('Enter your email.'), findsOneWidget);
      expect(find.text('Enter a password.'), findsOneWidget);

      await fillSignUp(tester, password: 'short');
      await tapText(tester, SignUpScreen.createLabel);
      expect(find.text('Use at least 8 characters.'), findsOneWidget);

      expect(auth.calls, isEmpty);
    });

    testWidgets('an email that already has an account says to log in', (
      tester,
    ) async {
      auth.addAccount(email, password);
      await openApp(tester, Routes.signUp);

      await fillSignUp(tester);
      await tapText(tester, SignUpScreen.createLabel);

      expect(find.text(AuthFailure.emailInUse.message), findsOneWidget);
      expect(currentPath(tester), Routes.signUp);
    });

    testWidgets('offline shows a message, not a crash', (tester) async {
      await openApp(tester, Routes.signUp);
      auth.failNext = AuthFailure.offline;

      await fillSignUp(tester);
      await tapText(tester, SignUpScreen.createLabel);

      expect(find.text(AuthFailure.offline.message), findsOneWidget);
    });

    testWidgets('I have an account swaps to Log in', (tester) async {
      await openApp(tester, Routes.signUp);
      await tapText(tester, SignUpScreen.haveAccountLabel);
      expect(currentPath(tester), Routes.signIn);
    });

    testWidgets('Skip for now goes on without an account', (tester) async {
      await openApp(tester, Routes.signUp);
      await tapText(tester, SignUpScreen.skipLabel);
      expect(find.text(home), findsWidgets);
      expect(auth.calls, isEmpty);
    });
  });

  group('Verify email', () {
    Future<void> openVerify(WidgetTester tester) async {
      await openApp(tester, Routes.signUp);
      await fillSignUp(tester);
      await tapText(tester, SignUpScreen.createLabel);
    }

    testWidgets('a wrong code says so and lets them try again', (
      tester,
    ) async {
      await openVerify(tester);

      await tester.enterText(field(VerifyEmailScreen.codeLabel), '000000');
      await tapText(tester, VerifyEmailScreen.verifyLabel);

      expect(
        find.text(AuthFailure.codeWrongOrExpired.message),
        findsOneWidget,
      );
      expect(auth.currentEmail, isNull);
    });

    testWidgets('the code field only takes 6 digits', (tester) async {
      await openVerify(tester);

      await tester.enterText(field(VerifyEmailScreen.codeLabel), '12ab3456789');
      final text = tester
          .widget<TextFormField>(field(VerifyEmailScreen.codeLabel))
          .controller!
          .text;
      expect(text, '123456');
    });

    testWidgets('Resend code sends a new one and says so', (tester) async {
      await openVerify(tester);

      await tapText(tester, VerifyEmailScreen.resendLabel);

      expect(auth.calls.last, 'resend $email');
      expect(find.text(VerifyEmailScreen.resentNote), findsOneWidget);
    });

    testWidgets('Back returns to Sign up to fix a mistyped email', (
      tester,
    ) async {
      await openVerify(tester);
      await pressAndroidBack(tester);
      expect(currentPath(tester), Routes.signUp);
      final kept = tester
          .widget<TextFormField>(field(SignUpScreen.emailLabel))
          .controller!
          .text;
      expect(kept, email, reason: 'fields are kept');
    });
  });

  group('Log in', () {
    Future<void> logIn(WidgetTester tester, String withPassword) async {
      await tester.enterText(field(LogInScreen.emailLabel), email);
      await tester.enterText(field(LogInScreen.passwordLabel), withPassword);
      await tapText(tester, LogInScreen.logInLabel);
    }

    testWidgets('the right password signs in and opens Home', (tester) async {
      auth.addAccount(email, password);
      await openApp(tester, Routes.signIn);

      await logIn(tester, password);

      expect(find.text(home), findsWidgets);
      expect(auth.currentEmail, email);
    });

    testWidgets('a wrong password shows a helpful error, not a crash', (
      tester,
    ) async {
      auth.addAccount(email, password);
      await openApp(tester, Routes.signIn);

      await logIn(tester, 'notthepassword');

      expect(
        find.text(AuthFailure.wrongEmailOrPassword.message),
        findsOneWidget,
      );
      expect(currentPath(tester), Routes.signIn);
      expect(auth.currentEmail, isNull);
    });

    testWidgets('an unconfirmed email goes to Verify for that email', (
      tester,
    ) async {
      auth.addAccount(email, password, confirmed: false);
      await openApp(tester, Routes.signIn);

      await logIn(tester, password);

      expect(currentPath(tester), Routes.verifyEmail);
      expect(find.text(VerifyEmailScreen.intro(email)), findsOneWidget);
    });

    testWidgets('the password can be shown and hidden', (tester) async {
      await openApp(tester, Routes.signIn);
      bool obscured() => tester
          .widget<TextField>(
            find.descendant(
              of: field(LogInScreen.passwordLabel),
              matching: find.byType(TextField),
            ),
          )
          .obscureText;

      expect(obscured(), isTrue);
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      expect(obscured(), isFalse);
    });

    testWidgets('New here? Take the quiz opens question 1', (tester) async {
      await openApp(tester, Routes.signIn);
      await tapText(tester, LogInScreen.takeQuizLabel);
      expect(currentPath(tester), Routes.quiz(1));
    });
  });

  group('Signed in', () {
    testWidgets('Log in and Sign up go straight to Home', (tester) async {
      auth = FakeAuthRepository(signedInAs: email);
      for (final location in [Routes.signIn, Routes.signUp]) {
        await openApp(tester, location);
        expect(find.text(home), findsWidgets, reason: location);
      }
    });

    testWidgets('signing out clears the saved quiz and region', (
      tester,
    ) async {
      auth = FakeAuthRepository(signedInAs: email);
      final drafts = InMemoryQuizDraftStore();
      final regions = InMemoryRegionStore();
      final quiz = QuizSession.ready(buildTestQuiz(), store: drafts);
      final region = RegionSession.ready(
        realPayCopy(),
        regions,
        region: Region.values.first,
      );
      await openApp(
        tester,
        Routes.home,
        quizSession: quiz,
        regionSession: region,
      );
      final first = quiz.quiz!.questions.first;
      quiz.pick(first, first.options.first.id);
      expect(quiz.answers.answeredCount, 1);

      final context = tester.element(find.text(home).first);
      await AuthScope.read(context).signOut();
      await tester.pumpAndSettle();

      expect(auth.currentEmail, isNull);
      expect(quiz.answers.answeredCount, 0);
      expect(drafts.saved, isNull);
      expect(region.region, isNull);
    });
  });

  group('Google sign-in (#22)', () {
    const gmail = 'you@gmail.com';

    for (final screen in [Routes.signIn, Routes.signUp]) {
      testWidgets('$screen: picking an account signs in and opens Home', (
        tester,
      ) async {
        auth.nextGoogleEmail = gmail;
        await openApp(tester, screen);

        await tapText(tester, GoogleSignInSection.label);

        expect(find.text(home), findsWidgets);
        expect(auth.currentEmail, gmail);
      });
    }

    testWidgets('cancelling stays on Log in with no error', (tester) async {
      auth.nextGoogleEmail = null;
      await openApp(tester, Routes.signIn);

      await tapText(tester, GoogleSignInSection.label);

      expect(currentPath(tester), Routes.signIn);
      expect(auth.calls, contains('google'));
      expect(find.byType(FormErrorText), findsNothing);
      expect(auth.currentEmail, isNull);
    });

    testWidgets('a failure says so and suggests email instead', (
      tester,
    ) async {
      auth.failNext = AuthFailure.googleFailed;
      await openApp(tester, Routes.signIn);

      await tapText(tester, GoogleSignInSection.label);

      expect(find.text(AuthFailure.googleFailed.message), findsOneWidget);
      expect(currentPath(tester), Routes.signIn);
    });

    testWidgets('no Google button when this build can\'t offer it', (
      tester,
    ) async {
      auth.googleEnabled = false;
      await openApp(tester, Routes.signIn);

      expect(find.text(GoogleSignInSection.label), findsNothing);
      expect(find.text(GoogleSignInSection.orWithEmail), findsNothing);
    });
  });

  group('Forgot password (#118)', () {
    const newPassword = 'brandnewpassword';

    Future<void> sendCode(WidgetTester tester, String toEmail) async {
      await openApp(tester, Routes.signIn);
      await tapText(tester, LogInScreen.forgotLabel);
      await type(tester, ForgotPasswordScreen.emailLabel, toEmail);
      await tapText(tester, ForgotPasswordScreen.sendLabel);
    }

    Future<void> enterCode(WidgetTester tester, String code) async {
      await type(tester, ResetPasswordScreen.codeLabel, code);
      await type(tester, ResetPasswordScreen.passwordLabel, newPassword);
      await tapText(tester, ResetPasswordScreen.saveLabel);
    }

    testWidgets('Log in > Forgot password? > code > new password > Home', (
      tester,
    ) async {
      auth.addAccount(email, password);
      await sendCode(tester, email);

      expect(currentPath(tester), Routes.resetPassword);
      expect(find.text(ResetPasswordScreen.intro(email)), findsOneWidget);

      await enterCode(tester, FakeAuthRepository.code);

      expect(find.text(home), findsWidgets);
      expect(auth.currentEmail, email);
      expect(auth.passwordOf(email), newPassword);
    });

    testWidgets('an email with no account looks exactly the same', (
      tester,
    ) async {
      // No account enumeration: the same screen and words either way.
      const stranger = 'nobody@example.com';
      await sendCode(tester, stranger);

      expect(currentPath(tester), Routes.resetPassword);
      expect(find.text(ResetPasswordScreen.intro(stranger)), findsOneWidget);
      expect(auth.calls.last, 'sendReset $stranger');
    });

    testWidgets('the screen points Google and GitHub users to their button', (
      tester,
    ) async {
      await openApp(tester, Routes.forgotPassword);
      expect(find.text(ForgotPasswordScreen.socialNote), findsOneWidget);
    });

    testWidgets('a bad email is caught before anything is sent', (
      tester,
    ) async {
      await sendCode(tester, 'not-an-email');

      expect(currentPath(tester), Routes.forgotPassword);
      expect(auth.calls.where((c) => c.startsWith('sendReset')), isEmpty);
    });

    testWidgets('a wrong code says so and keeps the old password', (
      tester,
    ) async {
      auth.addAccount(email, password);
      await sendCode(tester, email);

      await enterCode(tester, '000000');

      expect(find.text(AuthFailure.codeWrongOrExpired.message), findsOneWidget);
      expect(currentPath(tester), Routes.resetPassword);
      expect(auth.passwordOf(email), password);
    });

    testWidgets('a short new password is caught before the code is used', (
      tester,
    ) async {
      auth.addAccount(email, password);
      await sendCode(tester, email);

      await type(
        tester,
        ResetPasswordScreen.codeLabel,
        FakeAuthRepository.code,
      );
      await type(tester, ResetPasswordScreen.passwordLabel, 'short');
      await tapText(tester, ResetPasswordScreen.saveLabel);

      expect(auth.calls.where((c) => c.startsWith('reset ')), isEmpty);
    });

    testWidgets('Resend code sends another and says so', (tester) async {
      await sendCode(tester, email);
      auth.calls.clear();

      await tapText(tester, ResetPasswordScreen.resendLabel);

      expect(auth.calls, ['sendReset $email']);
      expect(find.text(ResetPasswordScreen.resentNote), findsOneWidget);
    });

    testWidgets('offline shows a message, not a crash', (tester) async {
      auth.failNext = AuthFailure.offline;
      await sendCode(tester, email);

      expect(find.text(AuthFailure.offline.message), findsOneWidget);
      expect(currentPath(tester), Routes.forgotPassword);
    });

    testWidgets('opening Reset with no code sent goes back to Forgot', (
      tester,
    ) async {
      await openApp(tester, Routes.resetPassword);
      expect(currentPath(tester), Routes.forgotPassword);
    });
  });

  testWidgets('no overflow at 200% text on any auth screen', (tester) async {
    for (final location in [
      Routes.signIn,
      Routes.signUp,
      Routes.forgotPassword,
    ]) {
      await openApp(tester, location, textScale: 2);
      expect(tester.takeException(), isNull, reason: location);
    }
    await openApp(tester, Routes.signUp, textScale: 2);
    await fillSignUp(tester);
    await tapText(tester, SignUpScreen.createLabel);
    expect(currentPath(tester), Routes.verifyEmail);
    expect(tester.takeException(), isNull);
  });

  testWidgets('no overflow at 200% text on Reset password', (tester) async {
    await openApp(tester, Routes.forgotPassword, textScale: 2);
    await type(tester, ForgotPasswordScreen.emailLabel, email);
    await tapText(tester, ForgotPasswordScreen.sendLabel);
    expect(currentPath(tester), Routes.resetPassword);
    expect(tester.takeException(), isNull);
  });
}
