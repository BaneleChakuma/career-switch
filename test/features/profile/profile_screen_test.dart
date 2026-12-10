import 'package:career_switch/app.dart';
import 'package:career_switch/features/matching/data/chosen_role_store.dart';
import 'package:career_switch/features/matching/presentation/chosen_role_session.dart';
import 'package:career_switch/features/pay/data/pay_repository.dart';
import 'package:career_switch/features/pay/domain/region.dart';
import 'package:career_switch/features/pay/presentation/region_session.dart';
import 'package:career_switch/features/profile/profile_screen.dart';
import 'package:career_switch/features/quiz/presentation/quiz_session.dart';
import 'package:career_switch/router/routes.dart';
import 'package:career_switch/theme/app_theme.dart';
import 'package:career_switch/widgets/app_nav_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_auth.dart';
import '../../helpers/test_pay.dart';
import '../../helpers/test_privacy.dart';
import '../../helpers/test_quiz.dart';
import '../../helpers/test_results.dart';

const email = 'you@example.com';

late FakeAuthRepository auth;
late QuizSession quiz;
late RegionSession region;
late InMemoryChosenRoleStore chosenRole;

/// The path of the screen on show. Tab screens have no Scaffold of their
/// own (the shell has it), so this asks the router rather than a Scaffold.
String path(WidgetTester tester) {
  final router = GoRouter.of(tester.element(find.byType(Navigator).first));
  return router.routerDelegate.currentConfiguration.last.matchedLocation;
}

Future<void> openProfile(
  WidgetTester tester, {
  bool signedIn = true,
  String? chosenRoleId,
  double textScale = 1,
  double width = 360,
}) async {
  tester.view.physicalSize = Size(width, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  auth = FakeAuthRepository(signedInAs: signedIn ? email : null);
  auth.nameAccount(email, 'Banele', 'Chakuma');
  quiz = QuizSession.ready(buildTestQuiz());
  region = RegionSession.ready(
    realPayCopy(),
    InMemoryRegionStore(),
    region: Region.values.first,
  );

  await tester.pumpWidget(
    CareerSwitchApp(
      key: UniqueKey(),
      initialLocation: Routes.profile,
      consentSession: decidedConsent(),
      quizSession: quiz,
      regionSession: region,
      chosenRoleSession: ChosenRoleSession(
        chosenRole = InMemoryChosenRoleStore(chosenRoleId),
      ),
      resultsContent: Future.value(realResultsContent()),
      authRepository: auth,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void finishQuiz() {
  for (final question in quiz.quiz!.questions) {
    quiz.pick(question, question.options.first.id);
  }
  quiz.finish();
}

void main() {
  tearDown(() => auth.dispose());

  testWidgets('shows the name, email, sign-in method and target role', (
    tester,
  ) async {
    await openProfile(tester);

    expect(find.text('Banele Chakuma'), findsOneWidget);
    expect(find.text(email), findsOneWidget);
    expect(find.text('BC'), findsOneWidget);
    expect(find.text(ProfileScreen.signedInWith), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text(ProfileScreen.targetRole), findsOneWidget);
    expect(find.text(ProfileScreen.noRoleYet), findsOneWidget);
  });

  testWidgets('shows the role picked with "Start this plan" (#23)', (
    tester,
  ) async {
    await openProfile(tester, chosenRoleId: 'qa');
    expect(find.text('QA Tester'), findsOneWidget);
    expect(find.text(ProfileScreen.noRoleYet), findsNothing);
  });

  group('Retake the quiz', () {
    testWidgets('starts the quiz again and keeps the old results', (
      tester,
    ) async {
      await openProfile(tester);
      finishQuiz();
      final finished = quiz.answers;

      await tap(tester, ProfileScreen.retakeLabel);

      expect(path(tester), Routes.quiz(1));
      expect(quiz.answers.answeredCount, 0);
      expect(quiz.resultAnswers, same(finished));
    });

    testWidgets('Back from the quiz returns to Profile', (tester) async {
      await openProfile(tester);
      await tap(tester, ProfileScreen.retakeLabel);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text(ProfileScreen.title), findsWidgets);
    });
  });

  group('Log out', () {
    testWidgets('asks first; Cancel keeps you signed in', (tester) async {
      await openProfile(tester);

      await tap(tester, ProfileScreen.logOutLabel);
      expect(find.text(ProfileScreen.logOutTitle), findsOneWidget);
      await tap(tester, ProfileScreen.cancelLabel);

      expect(auth.currentEmail, email);
      expect(find.text('Banele Chakuma'), findsOneWidget);
    });

    testWidgets('clears local personal data and lands on Welcome', (
      tester,
    ) async {
      await openProfile(tester, chosenRoleId: 'qa');
      final question = quiz.quiz!.questions.first;
      quiz.pick(question, question.options.first.id);

      await tap(tester, ProfileScreen.logOutLabel);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(ProfileScreen.logOutLabel),
        ),
      );
      await tester.pumpAndSettle();

      expect(auth.currentEmail, isNull);
      expect(quiz.answers.answeredCount, 0);
      expect(region.region, isNull);
      expect(chosenRole.saved, isNull);
      expect(path(tester), Routes.welcome);
    });
  });

  group('signed out', () {
    testWidgets('offers Create account and Log in, and no Log out', (
      tester,
    ) async {
      await openProfile(tester, signedIn: false);

      expect(find.text(ProfileScreen.guestTitle), findsOneWidget);
      expect(find.text(ProfileScreen.logOutLabel), findsNothing);
      expect(find.text(ProfileScreen.signedInWith), findsNothing);

      await tap(tester, ProfileScreen.createAccountLabel);
      expect(path(tester), Routes.signUp);
    });

    testWidgets('Log in opens Log in', (tester) async {
      await openProfile(tester, signedIn: false);
      await tap(tester, ProfileScreen.logInLabel);
      expect(path(tester), Routes.signIn);
    });
  });

  testWidgets('Privacy policy opens the policy', (tester) async {
    await openProfile(tester);
    await tap(tester, ProfileScreen.privacyLabel);
    expect(path(tester), Routes.privacy);
  });

  testWidgets('the bottom tabs switch between Home, Plan and Profile', (
    tester,
  ) async {
    await openProfile(tester);
    NavigationBar bar() => tester.widget(find.byType(NavigationBar));
    expect(bar().selectedIndex, 2);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(path(tester), Routes.home);
    expect(bar().selectedIndex, 0);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(path(tester), Routes.profile);
    expect(AppNavBar.tabs.map((t) => t.label), ['Home', 'Plan', 'Profile']);
  });

  testWidgets('row actions sit at the right edge, as in the prototype', (
    tester,
  ) async {
    // Wide, because the test font makes every letter a full square: at
    // 360 the action wraps under the label, as it does at large text.
    const width = 600.0;
    await openProfile(tester, width: width);
    final label = tester.getTopLeft(find.text(ProfileScreen.retakeLabel));
    final action = tester.getTopRight(find.text(ProfileScreen.retakeAction));
    // Screen padding plus the row's own padding, on each side.
    const inset = AppSpacing.screenPadding + AppSpacing.cardPadding;
    expect(label.dx, closeTo(inset, 2));
    expect(action.dx, closeTo(width - inset, 2));
  });

  testWidgets('no overflow at 200% text, signed in or out', (tester) async {
    await openProfile(tester, textScale: 2);
    expect(tester.takeException(), isNull);
    await openProfile(tester, signedIn: false, textScale: 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('meets tap target and label guidelines', (tester) async {
    final handle = tester.ensureSemantics();
    await openProfile(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });
}
