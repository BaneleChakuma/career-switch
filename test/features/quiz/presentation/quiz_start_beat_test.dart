import 'package:career_switch/app.dart';
import 'package:career_switch/features/onboarding/welcome_screen.dart';
import 'package:career_switch/features/quiz/presentation/quiz_question_screen.dart';
import 'package:career_switch/features/quiz/presentation/quiz_session.dart';
import 'package:career_switch/router/routes.dart';
import 'package:career_switch/theme/app_theme.dart';
import 'package:career_switch/widgets/stepping_stones_loader.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/test_privacy.dart';
import '../../../helpers/test_quiz.dart';

/// Starting the quiz shows the stepping stones on purpose, even though the
/// quiz is already loaded.
void main() {
  const justBefore = Duration(milliseconds: 100);

  testWidgets('"Start the quiz" plays the stepping stones, then question 1',
      (tester) async {
    await tester.pumpWidget(
      CareerSwitchApp(
        consentSession: decidedConsent(),
        quizSession: QuizSession.ready(buildTestQuiz()),
      ),
    );
    await tester.tap(find.text(WelcomeScreen.startQuizLabel));
    await tester.pump(); // Start the push.
    await tester.pump(const Duration(seconds: 1)); // Finish the transition.

    expect(find.byType(SteppingStonesLoader), findsOneWidget);
    expect(find.text(QuizQuestionScreen.loadingLabel), findsOneWidget);
    expect(find.byKey(QuizQuestionScreen.nextKey), findsNothing);

    await tester.pump(
      AppDurations.quizStartBeat - const Duration(seconds: 1) - justBefore,
    );
    expect(find.byType(SteppingStonesLoader), findsOneWidget);

    await tester.pump(justBefore);
    await tester.pump();
    expect(find.byType(SteppingStonesLoader), findsNothing);
    expect(find.byKey(QuizQuestionScreen.nextKey), findsOneWidget);
  });

  testWidgets('"Continue the quiz" goes straight to the question',
      (tester) async {
    await tester.pumpWidget(
      CareerSwitchApp(
        consentSession: decidedConsent(),
        quizSession: QuizSession.ready(buildTestQuiz()),
        initialLocation: Routes.quizResumed(1),
      ),
    );
    await tester.pump();
    expect(find.byType(SteppingStonesLoader), findsNothing);
    expect(find.byKey(QuizQuestionScreen.nextKey), findsOneWidget);
  });

  testWidgets('later questions never hold a loaded quiz back', (tester) async {
    await tester.pumpWidget(
      CareerSwitchApp(
        consentSession: decidedConsent(),
        quizSession: QuizSession.ready(buildTestQuiz()),
        initialLocation: Routes.quiz(2),
      ),
    );
    await tester.pump();
    expect(find.byKey(QuizQuestionScreen.nextKey), findsOneWidget);
  });
}
