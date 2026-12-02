import 'package:career_switch/app.dart';
import 'package:career_switch/features/onboarding/welcome_screen.dart';
import 'package:career_switch/features/quiz/presentation/quiz_question_screen.dart';
import 'package:career_switch/features/quiz/presentation/quiz_session.dart';
import 'package:career_switch/router/routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/router.dart';
import '../../../helpers/test_quiz.dart';
import '../../../helpers/test_privacy.dart';

/// #120: picking "Something else" shows an optional "What do you do?" box.
void main() {
  final otherField = find.byKey(QuizQuestionScreen.otherTextKey);

  Future<QuizSession> openQuestion1(
    WidgetTester tester, {
    double textScale = 1,
  }) async {
    // A phone-sized screen. The app owns and disposes the session.
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final session = QuizSession.ready(buildTestQuiz());
    await tester.pumpWidget(
      CareerSwitchApp(
        consentSession: decidedConsent(),
        quizSession: session,
      ),
    );
    await tester.ensureVisible(find.text(WelcomeScreen.startQuizLabel));
    await tester.tap(find.text(WelcomeScreen.startQuizLabel));
    await tester.pumpAndSettle();
    return session;
  }

  // At 200% text an option can be below the fold, where the ListView
  // hasn't built it yet, so scroll until it exists.
  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.scrollUntilVisible(
      find.text(text),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> tapNext(WidgetTester tester) async {
    await tester.tap(find.byKey(QuizQuestionScreen.nextKey));
    await tester.pumpAndSettle();
  }

  testWidgets('the box is hidden until "Something else" is picked', (
    tester,
  ) async {
    await openQuestion1(tester);
    expect(otherField, findsNothing);

    await tapText(tester, 'I am bored');
    expect(otherField, findsNothing);

    await tapText(tester, 'Something else');
    expect(otherField, findsOneWidget);
    expect(find.text(QuizQuestionScreen.otherTextLabel), findsOneWidget);
    expect(find.text(QuizQuestionScreen.otherTextHelper), findsOneWidget);
  });

  testWidgets('leaving it empty, Next still works', (tester) async {
    final session = await openQuestion1(tester);

    await tapText(tester, 'Something else');
    await tapNext(tester);

    expect(currentPath(tester), Routes.quiz(2));
    expect(session.answers.otherTextFor('q1'), isNull);
  });

  testWidgets('what is typed is saved with the answers', (tester) async {
    final session = await openQuestion1(tester);

    await tapText(tester, 'Something else');
    await tester.enterText(otherField, 'Nurse');
    await tester.pump();
    expect(session.answers.otherTextFor('q1'), 'Nurse');
    expect(session.answers.selectedFor('q1'), ['q1_c']);

    // Still there after going forward and back.
    await tester.ensureVisible(find.byKey(QuizQuestionScreen.nextKey));
    await tapNext(tester);
    await pressAndroidBack(tester);
    expect(find.text('Nurse'), findsOneWidget);
  });

  testWidgets('picking another answer hides the box and drops the text', (
    tester,
  ) async {
    final session = await openQuestion1(tester);

    await tapText(tester, 'Something else');
    await tester.enterText(otherField, 'Nurse');
    await tester.pump();
    await tapText(tester, 'Tech excites me');

    expect(otherField, findsNothing);
    expect(session.answers.otherTextFor('q1'), isNull);
  });

  testWidgets('the box has an accessible label and is 48dp tall', (
    tester,
  ) async {
    await openQuestion1(tester);
    await tapText(tester, 'Something else');

    // TalkBack reads the label first, then the example and helper line.
    final handle = tester.ensureSemantics();
    final node = tester.getSemantics(find.byType(TextField));
    expect(node.label, startsWith(QuizQuestionScreen.otherTextLabel));
    expect(node.flagsCollection.isTextField, isTrue);
    handle.dispose();

    expect(
      tester.getSize(find.byType(TextField)).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('does not overflow at 200% text', (tester) async {
    await openQuestion1(tester, textScale: 2);
    await tapText(tester, 'Something else');
    expect(tester.takeException(), isNull);
  });
}
