import 'package:career_switch/app.dart';
import 'package:career_switch/features/onboarding/welcome_screen.dart';
import 'package:career_switch/features/quiz/data/quiz_repository.dart';
import 'package:career_switch/features/quiz/presentation/quiz_question_screen.dart';
import 'package:career_switch/features/quiz/presentation/quiz_session.dart';
import 'package:career_switch/widgets/answer_option.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import '../../../helpers/test_privacy.dart';

/// The real quiz file, through the real screens, at 200% text on a
/// small phone: every question must be reachable and nothing may overflow.
void main() {
  testWidgets(
      'all questions can be answered at 200% text without '
      'overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    // The real assets/quiz/questions.json. Reading an asset is real file
    // I/O, which doesn't finish inside a widget test's fake clock, so it is
    // loaded with runAsync and handed to the app ready.
    final quiz = await tester.runAsync(() => loadQuiz(rootBundle));
    await tester.pumpWidget(
      CareerSwitchApp(
        consentSession: decidedConsent(),
        quizSession: QuizSession.ready(quiz!),
      ),
    );
    await tester.pumpAndSettle();
    // At 200% text Welcome scrolls, so bring the button into view first.
    await tester.ensureVisible(find.text(WelcomeScreen.startQuizLabel));
    await tester.tap(find.text(WelcomeScreen.startQuizLabel));
    await tester.pumpAndSettle();

    final total = quiz.questions.length;
    for (var number = 1; number <= total; number++) {
      expect(
        find.text('Question $number of $total'),
        findsOneWidget,
        reason: 'question $number',
      );
      expect(tester.takeException(), isNull, reason: 'question $number');

      // Scroll to the first option, as a person would (a ListView only
      // builds what is on screen), pick it and move on.
      // (Wait for any option: `.first` throws while there are none yet.)
      final options = find.byType(AnswerOption);
      await tester.scrollUntilVisible(
        options,
        100,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      // scrollUntilVisible stops as soon as the option peeks in; scroll it
      // fully into view so the tap doesn't land on the Next bar below.
      await tester.ensureVisible(options.first);
      await tester.pumpAndSettle();
      await tester.tap(options.first);
      await tester.pumpAndSettle();

      if (number < total) {
        await tester.tap(find.byKey(QuizQuestionScreen.nextKey));
        await tester.pumpAndSettle();
      }
    }
    expect(tester.takeException(), isNull);
  });
}
