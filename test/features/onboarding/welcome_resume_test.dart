import 'package:career_switch/app.dart';
import 'package:career_switch/features/onboarding/welcome_screen.dart';
import 'package:career_switch/features/quiz/data/quiz_draft_store.dart';
import 'package:career_switch/features/quiz/domain/quiz_answers.dart';
import 'package:career_switch/features/quiz/domain/quiz_draft.dart';
import 'package:career_switch/features/quiz/presentation/quiz_question_screen.dart';
import 'package:career_switch/features/quiz/presentation/quiz_session.dart';
import 'package:career_switch/router/routes.dart';
import 'package:career_switch/theme/app_theme.dart';
import 'package:career_switch/widgets/answer_option.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/router.dart';
import '../../helpers/test_quiz.dart';
import '../../helpers/test_privacy.dart';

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
    await tester.pumpWidget(
      CareerSwitchApp(
        consentSession: decidedConsent(),
        quizSession: session,
      ),
    );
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
      CareerSwitchApp(
        consentSession: decidedConsent(),
        quizSession: session,
        initialLocation: Routes.quiz(1),
      ),
    );
    await tester.pumpAndSettle();

    expect(isSelected(tester, 'Tech excites me'), isTrue);
    expect(isSelected(tester, 'I am bored'), isFalse);
  });

  /// Opens the confirm dialog from Welcome.
  Future<void> openConfirm(WidgetTester tester) async {
    await tap(tester, WelcomeScreen.startAgainLabel);
    expect(find.byType(AlertDialog), findsOneWidget);
  }

  Finder inDialog(String text) => find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(text),
      );

  testWidgets('Start again asks first, then clears the saved answers', (
    tester,
  ) async {
    final store = savedAfterQuestion1();
    final session = await openApp(tester, store);

    await openConfirm(tester);
    expect(inDialog(WelcomeScreen.confirmTitle), findsOneWidget);
    expect(inDialog(WelcomeScreen.confirmMessage), findsOneWidget);

    await tester.tap(inDialog(WelcomeScreen.startAgainLabel));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(currentPath(tester), Routes.quiz(1));
    expect(session.answers.answeredCount, 0);
    expect(store.saved, isNull);
  });

  testWidgets('Cancel keeps everything', (tester) async {
    final store = savedAfterQuestion1();
    final saved = store.saved;
    final session = await openApp(tester, store);

    await openConfirm(tester);
    await tester.tap(inDialog(WelcomeScreen.cancelLabel));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(currentPath(tester), Routes.welcome);
    expect(session.answers.selectedFor('q1'), ['q1_b']);
    expect(store.saved, saved);
    expect(find.text(WelcomeScreen.continueQuizLabel), findsOneWidget);
  });

  testWidgets('Android back closes the dialog like Cancel', (tester) async {
    final session = await openApp(tester, savedAfterQuestion1());

    await openConfirm(tester);
    await pressAndroidBack(tester);

    expect(find.byType(AlertDialog), findsNothing);
    expect(session.answers.answeredCount, 1);
  });

  testWidgets('the dialog makes sense with TalkBack', (tester) async {
    await openApp(tester, savedAfterQuestion1());
    await openConfirm(tester);

    final handle = tester.ensureSemantics();
    // The dialog is announced by its question, as a new screen, then
    // its message.
    final dialog = tester.getSemantics(find.byType(AlertDialog));
    final route = <SemanticsNode>[];
    dialog.visitChildren((child) {
      route.add(child);
      return true;
    });
    expect(
      route.single,
      isSemantics(
        label: WelcomeScreen.confirmTitle,
        scopesRoute: true,
        namesRoute: true,
      ),
    );
    expect(
      find.bySemanticsLabel(WelcomeScreen.confirmMessage),
      findsOneWidget,
    );
    // Both buttons are buttons, named by their words.
    for (final label in [
      WelcomeScreen.cancelLabel,
      WelcomeScreen.startAgainLabel,
    ]) {
      final button = find.ancestor(
        of: inDialog(label),
        matching: find.byType(TextButton),
      );
      expect(
        tester.getSemantics(button),
        isSemantics(
          label: label,
          isButton: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSize(button).height,
        greaterThanOrEqualTo(AppSpacing.minTouchTarget),
      );
    }
    handle.dispose();
  });

  testWidgets('the dialog does not overflow at 200% text', (tester) async {
    await openApp(tester, savedAfterQuestion1(), textScale: 2);
    await openConfirm(tester);

    expect(tester.takeException(), isNull);
    // Both choices can still be reached.
    await tester.ensureVisible(inDialog(WelcomeScreen.startAgainLabel));
    await tester.ensureVisible(inDialog(WelcomeScreen.cancelLabel));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Back after continuing goes to the previous question', (
    tester,
  ) async {
    // Questions 1 and 2 answered: continue opens question 3.
    final store = InMemoryQuizDraftStore(
      encodeQuizDraft(
        quiz,
        const QuizAnswers()
            .pick(quiz.questions[0], 'q1_b')
            .pick(quiz.questions[1], 'q2_c'),
      ),
    );
    await openApp(tester, store);
    await tap(tester, WelcomeScreen.continueQuizLabel);
    expect(currentPath(tester), Routes.quiz(3));

    await pressAndroidBack(tester);
    expect(currentPath(tester), Routes.quiz(2));
    expect(isSelected(tester, 'Not for me'), isTrue);

    // The app bar's back arrow does the same.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(currentPath(tester), Routes.quiz(1));
    expect(isSelected(tester, 'Tech excites me'), isTrue);

    // Only Back on the first question returns to Welcome.
    await pressAndroidBack(tester);
    expect(currentPath(tester), Routes.welcome);
  });

  testWidgets('after continuing, Next and Back still work as usual', (
    tester,
  ) async {
    await openApp(tester, savedAfterQuestion1());
    await tap(tester, WelcomeScreen.continueQuizLabel);
    expect(currentPath(tester), Routes.quiz(2));

    await pressAndroidBack(tester);
    expect(currentPath(tester), Routes.quiz(1));

    await tester.tap(find.byKey(QuizQuestionScreen.nextKey));
    await tester.pumpAndSettle();
    expect(currentPath(tester), Routes.quiz(2));

    // Back from a question reached with Next pops as normal.
    await pressAndroidBack(tester);
    expect(currentPath(tester), Routes.quiz(1));
    await pressAndroidBack(tester);
    expect(currentPath(tester), Routes.welcome);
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
