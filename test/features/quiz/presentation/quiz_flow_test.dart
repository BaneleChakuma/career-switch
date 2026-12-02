import 'package:career_switch/app.dart';
import 'package:career_switch/features/onboarding/welcome_screen.dart';
import 'package:career_switch/features/quiz/presentation/quiz_question_screen.dart';
import 'package:career_switch/features/quiz/presentation/quiz_session.dart';
import 'package:career_switch/router/routes.dart';
import 'package:career_switch/widgets/answer_option.dart';
import 'package:career_switch/widgets/progress_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/router.dart';
import '../../../helpers/test_quiz.dart';
import '../../../helpers/test_privacy.dart';

/// #12: one question per screen, with progress, selection rules and back.
void main() {
  /// Opens the app on Welcome with the small test quiz and taps
  /// "Start the quiz", the way a tester starts.
  Future<void> startQuiz(WidgetTester tester) async {
    await tester.pumpWidget(
      CareerSwitchApp(
        consentSession: decidedConsent(),
        quizSession: QuizSession.ready(buildTestQuiz()),
      ),
    );
    await tester.tap(find.text(WelcomeScreen.startQuizLabel));
    await tester.pumpAndSettle();
  }

  AnswerOption option(WidgetTester tester, String label) =>
      tester.widget<AnswerOption>(find.widgetWithText(AnswerOption, label));

  FilledButton nextButton(WidgetTester tester) => tester.widget<FilledButton>(
        find.descendant(
          of: find.byKey(QuizQuestionScreen.nextKey),
          matching: find.byType(FilledButton),
        ),
      );

  Future<void> tapOption(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  Future<void> tapNext(WidgetTester tester) async {
    await tester.tap(find.byKey(QuizQuestionScreen.nextKey));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the section, "Question X of N" and progress', (
    tester,
  ) async {
    await startQuiz(tester);

    expect(currentPath(tester), Routes.quiz(1));
    expect(find.text('Why you want to switch'), findsOneWidget);
    expect(find.text('What is pulling you towards tech?'), findsOneWidget);
    expect(find.text('Question 1 of 3'), findsOneWidget);
    final bar = tester.widget<ProgressBar>(find.byType(ProgressBar));
    expect(bar.value, closeTo(1 / 3, 0.001));
    expect(find.byType(AnswerOption), findsNWidgets(3));

    await tapOption(tester, 'I am bored');
    await tapNext(tester);
    expect(find.text('Question 2 of 3'), findsOneWidget);
    expect(
      tester.widget<ProgressBar>(find.byType(ProgressBar)).value,
      closeTo(2 / 3, 0.001),
    );
  });

  testWidgets('the question is a heading for screen readers', (tester) async {
    await startQuiz(tester);

    expect(
      tester.getSemantics(find.text('What is pulling you towards tech?')),
      matchesSemantics(
        label: 'What is pulling you towards tech?',
        isHeader: true,
      ),
    );
  });

  testWidgets('Next is disabled until the question is answered', (
    tester,
  ) async {
    await startQuiz(tester);

    expect(nextButton(tester).onPressed, isNull);
    expect(find.text(QuizQuestionScreen.pickToContinueLabel), findsOneWidget);

    await tapOption(tester, 'Tech excites me');
    expect(nextButton(tester).onPressed, isNotNull);
    expect(find.text(QuizQuestionScreen.nextLabel), findsOneWidget);
  });

  testWidgets('single choice keeps only the latest pick', (tester) async {
    await startQuiz(tester);

    await tapOption(tester, 'I am bored');
    await tapOption(tester, 'Tech excites me');

    expect(option(tester, 'I am bored').selected, isFalse);
    expect(option(tester, 'Tech excites me').selected, isTrue);
  });

  testWidgets('rating questions show their hint', (tester) async {
    await startQuiz(tester);
    await tapOption(tester, 'I am bored');
    await tapNext(tester);

    expect(
      find.text('How would you feel doing this as part of your job?'),
      findsOneWidget,
    );
  });

  testWidgets('multi choice says "Pick up to N" and enforces the max', (
    tester,
  ) async {
    await startQuiz(tester);
    await tapOption(tester, 'I am bored');
    await tapNext(tester);
    await tapOption(tester, 'Not sure');
    await tapNext(tester);

    expect(find.text('Pick up to 2'), findsOneWidget);

    await tapOption(tester, 'Calmed a customer');
    await tapOption(tester, 'Kept records');
    await tapOption(tester, 'Fixed a phone');

    expect(option(tester, 'Calmed a customer').selected, isTrue);
    expect(option(tester, 'Kept records').selected, isTrue);
    expect(option(tester, 'Fixed a phone').selected, isFalse);
    expect(
      find.text(QuizQuestionScreen.maxReachedMessage(2)),
      findsOneWidget,
      reason: 'the person is told why the 3rd pick did nothing',
    );

    // Unticking one frees a slot.
    await tapOption(tester, 'Kept records');
    await tapOption(tester, 'Fixed a phone');
    expect(option(tester, 'Fixed a phone').selected, isTrue);
  });

  testWidgets('back keeps earlier answers selected', (tester) async {
    await startQuiz(tester);
    await tapOption(tester, 'Tech excites me');
    await tapNext(tester);
    await tapOption(tester, 'Not for me');
    await tapNext(tester);

    await pressAndroidBack(tester);
    expect(find.text('Question 2 of 3'), findsOneWidget);
    expect(option(tester, 'Not for me').selected, isTrue);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Question 1 of 3'), findsOneWidget);
    expect(option(tester, 'Tech excites me').selected, isTrue);
    expect(nextButton(tester).onPressed, isNotNull);

    // Going forward again still shows the answer.
    await tapNext(tester);
    expect(option(tester, 'Not for me').selected, isTrue);
  });

  testWidgets('back from question 1 returns to Welcome', (tester) async {
    await startQuiz(tester);

    await pressAndroidBack(tester);
    expect(find.text(WelcomeScreen.headline), findsOneWidget);
  });

  testWidgets('a question number past the end shows Not found', (
    tester,
  ) async {
    await tester.pumpWidget(
      CareerSwitchApp(
        consentSession: decidedConsent(),
        quizSession: QuizSession.ready(buildTestQuiz()),
        initialLocation: Routes.quiz(4),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("We couldn't find that page"), findsOneWidget);
  });

  testWidgets('options are at least 48dp tall', (tester) async {
    await startQuiz(tester);

    for (final element in find.byType(AnswerOption).evaluate()) {
      expect(
        tester.getSize(find.byWidget(element.widget)).height,
        greaterThanOrEqualTo(48),
      );
    }
  });
}
