import 'package:career_switch/app.dart';
import 'package:career_switch/features/onboarding/welcome_screen.dart';
import 'package:career_switch/features/pay/data/pay_repository.dart';
import 'package:career_switch/features/pay/presentation/region_session.dart';
import 'package:career_switch/features/quiz/presentation/quiz_question_screen.dart';
import 'package:career_switch/features/quiz/presentation/quiz_session.dart';
import 'package:career_switch/router/routes.dart';
import 'package:career_switch/widgets/answer_option.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/router.dart';
import '../helpers/test_pay.dart';
import '../helpers/test_quiz.dart';
import '../helpers/test_results.dart';
import '../helpers/test_privacy.dart';

/// The app with the small 3-question test quiz, so these navigation tests
/// don't depend on the real quiz wording.
CareerSwitchApp testApp({Key? key, String? initialLocation}) => CareerSwitchApp(
      consentSession: decidedConsent(),
      key: key,
      initialLocation: initialLocation,
      quizSession: QuizSession.ready(buildTestQuiz()),
      regionSession: RegionSession.ready(payCopy, InMemoryRegionStore()),
      resultsContent: Future.value(results),
    );

final results = realResultsContent();

final payCopy = realPayCopy();
final regionTitle = payCopy.regionStep.title;

final quizLength = buildTestQuiz().questions.length;

Future<void> tapNext(WidgetTester tester) async {
  await tester.tap(find.text('Next'));
  await tester.pumpAndSettle();
}

/// Answers the question on screen with its first option, then taps Next.
Future<void> answerAndNext(WidgetTester tester) async {
  await tester.tap(find.byType(AnswerOption).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(QuizQuestionScreen.nextKey));
  await tester.pumpAndSettle();
}

/// The placeholder screens after Top matches, by Figma frame name, in the
/// order "Next" walks through them.
const placeholders = [
  '05 Role overview',
  '06 Skills check',
  '07 Learning plan',
  '08 Home dashboard',
  '09 Weekly check-in',
];

void main() {
  const welcomeHeadline = WelcomeScreen.headline;

  testWidgets('I already have an account opens Log in, and back returns', (
    tester,
  ) async {
    await tester.pumpWidget(testApp());

    await tester.tap(find.text('I already have an account'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsWidgets);

    await pressAndroidBack(tester);
    expect(find.text(welcomeHeadline), findsOneWidget);
  });

  testWidgets('the whole flow can be walked, and back retraces each step', (
    tester,
  ) async {
    await tester.pumpWidget(testApp());
    await tester.tap(find.text('Start the quiz'));
    await tester.pumpAndSettle();

    for (var step = 1; step <= quizLength; step++) {
      expect(find.text('Question $step of $quizLength'), findsOneWidget);
      await answerAndNext(tester);
    }

    // The region step comes between the quiz and the matches.
    expect(find.text(regionTitle), findsOneWidget);
    await tester.tap(find.text(payCopy.regionStep.skipLabel));
    await tester.pumpAndSettle();

    // Top matches: tapping the match card opens its role overview.
    expect(find.text(results.copy.title), findsOneWidget);
    await tester.tap(find.text('QA Tester'));
    await tester.pumpAndSettle();

    for (final (i, title) in placeholders.indexed) {
      expect(find.text(title), findsWidgets, reason: title);
      if (i < placeholders.length - 1) await tapNext(tester);
    }
    expect(find.text('Next'), findsNothing, reason: 'check-in is the end');

    for (final title in placeholders.reversed.skip(1)) {
      await pressAndroidBack(tester);
      expect(find.text(title), findsWidgets);
    }
    await pressAndroidBack(tester);
    expect(find.text(results.copy.title), findsOneWidget);
    await pressAndroidBack(tester);
    expect(find.text(regionTitle), findsOneWidget);
    for (var step = quizLength; step >= 1; step--) {
      await pressAndroidBack(tester);
      expect(find.text('Question $step of $quizLength'), findsOneWidget);
    }
    await pressAndroidBack(tester);
    expect(find.text(welcomeHeadline), findsOneWidget);
  });

  testWidgets('every route opens directly (deep links)', (tester) async {
    final locations = {
      Routes.quiz(1): 'Question 1 of $quizLength',
      Routes.region: regionTitle,
      // No answers yet, so Top matches says so.
      Routes.matches: results.copy.noResultsTitle,
      Routes.role('qa'): '05 Role overview',
      Routes.skills: '06 Skills check',
      Routes.plan: '07 Learning plan',
      Routes.home: '08 Home dashboard',
      Routes.checkIn: '09 Weekly check-in',
      Routes.profile: 'Profile',
      Routes.signIn: 'Welcome back',
      Routes.signUp: 'Save your matches',
      // Nobody is waiting for a code, so Verify sends them to Sign up.
      Routes.verifyEmail: 'Save your matches',
    };

    for (final MapEntry(key: location, value: title) in locations.entries) {
      await tester.pumpWidget(
        testApp(key: UniqueKey(), initialLocation: location),
      );
      await tester.pumpAndSettle();
      expect(find.text(title), findsWidgets, reason: location);
    }
  });

  testWidgets('an unknown path shows Not found with a way back', (
    tester,
  ) async {
    await tester.pumpWidget(testApp(initialLocation: '/no-such-page'));
    await tester.pumpAndSettle();
    expect(find.text("We couldn't find that page"), findsOneWidget);

    await tester.tap(find.text('Go to the start'));
    await tester.pumpAndSettle();
    expect(find.text(welcomeHeadline), findsOneWidget);
  });

  testWidgets('quiz steps outside the quiz show Not found', (tester) async {
    for (final step in ['0', '${quizLength + 1}', 'abc']) {
      await tester.pumpWidget(
        testApp(key: UniqueKey(), initialLocation: '/quiz/$step'),
      );
      await tester.pumpAndSettle();
      expect(
        find.text("We couldn't find that page"),
        findsOneWidget,
        reason: step,
      );
    }
  });
}
