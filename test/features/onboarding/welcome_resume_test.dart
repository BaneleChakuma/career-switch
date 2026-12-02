import 'package:career_switch/app.dart';
import 'package:career_switch/features/onboarding/welcome_screen.dart';
import 'package:career_switch/features/quiz/data/quiz_draft_store.dart';
import 'package:career_switch/features/quiz/domain/quiz_answers.dart';
import 'package:career_switch/features/quiz/domain/quiz_draft.dart';
import 'package:career_switch/features/quiz/presentation/quiz_question_screen.dart';
import 'package:career_switch/features/quiz/presentation/quiz_session.dart';
import 'package:career_switch/router/routes.dart';
import 'package:career_switch/widgets/answer_option.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/router.dart';
import '../../helpers/test_quiz.dart';

/// #121: an unfinished quiz can be continued from Welcome.
void main() {
  final quiz = buildTestQuiz();

  /// Opens the app the way it starts on a phone: the quiz loads, then the
  /// draft saved in [store] (if any) is restored.
  Future<QuizSession> openApp(
    WidgetTester tester,
    InMemoryQuizDraftStore store, {
    double textScale = 1,
  }) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final session = QuizSession(Future.value(quiz), store: store);
    await tester.pumpWidget(CareerSwitchApp(quizSession: session));
    await tester.pumpAndSettle();
    return session;
  }

  /// A store holding a quiz where question 1 is answered.
  InMemoryQuizDraftStore savedAfterQuestion1() => InMemoryQuizDraftStore(
        encodeQuizDraft(
          quiz,
          const QuizAnswers().pick(quiz.questions[0], 'q1_b'),
        ),
      );

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  bool isSelected(WidgetTester tester, String label) => tester
      .widget<AnswerOption>(find.widgetWithText(AnswerOption, label))
      .selected;

  testWidgets('with nothing saved, Welcome offers to start', (tester) async {
    await openApp(tester, InMemoryQuizDraftStore());

    expect(find.text(WelcomeScreen.startQuizLabel), findsOneWidget);
    expect(find.text(WelcomeScreen.continueQuizLabel), findsNothing);
    expect(find.text(WelcomeScreen.startAgainLabel), findsNothing);
  });

  testWidgets('continues from the next unanswered question', (tester) async {
    await openApp(tester, savedAfterQuestion1());

    expect(find.text(WelcomeScreen.startQuizLabel), findsNothing);
    expect(find.text(WelcomeScreen.resumeNote(2, 3)), findsOneWidget);

    await tap(tester, WelcomeScreen.continueQuizLabel);
    expect(currentPath(tester), Routes.quiz(2));
  });

  testWidgets('a restored answer shows as picked', (tester) async {
    final session = QuizSession(
      Future.value(quiz),
      store: savedAfterQuestion1(),
    );
    await tester.pumpWidget(
      CareerSwitchApp(quizSession: session, initialLocation: Routes.quiz(1)),
    );
    await tester.pumpAndSettle();

    expect(isSelected(tester, 'Tech excites me'), isTrue);
    expect(isSelected(tester, 'I am bored'), isFalse);
  });

  testWidgets('Start again clears the saved answers', (tester) async {
    final store = savedAfterQuestion1();
    final session = await openApp(tester, store);

    await tap(tester, WelcomeScreen.startAgainLabel);

    expect(currentPath(tester), Routes.quiz(1));
    expect(session.answers.answeredCount, 0);
    expect(store.saved, isNull);
  });

  testWidgets('going back to Welcome mid-quiz offers to continue', (
    tester,
  ) async {
    await openApp(tester, InMemoryQuizDraftStore());
    await tap(tester, WelcomeScreen.startQuizLabel);
    await tap(tester, 'I am bored');
    await pressAndroidBack(tester);

    expect(find.text(WelcomeScreen.continueQuizLabel), findsOneWidget);
  });

  testWidgets('finishing the quiz clears the saved draft', (tester) async {
    final store = savedAfterQuestion1();
    final session = await openApp(tester, store);

    await tap(tester, WelcomeScreen.continueQuizLabel);
    for (final label in ["I'd enjoy it", 'Kept records']) {
      await tap(tester, label);
      await tester.tap(find.byKey(QuizQuestionScreen.nextKey));
      await tester.pumpAndSettle();
    }

    expect(currentPath(tester), Routes.region);
    expect(store.saved, isNull);
    expect(session.hasUnfinishedQuiz, isFalse);
    expect(session.answers.answeredCount, 3);
  });

  testWidgets('does not overflow at 200% text with a saved quiz', (
    tester,
  ) async {
    await openApp(tester, savedAfterQuestion1(), textScale: 2);
    expect(find.text(WelcomeScreen.continueQuizLabel), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
