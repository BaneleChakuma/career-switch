import 'package:career_switch/app.dart';
import 'package:career_switch/features/auth/presentation/log_in_screen.dart';
import 'package:career_switch/features/connection/presentation/online_gate.dart';
import 'package:career_switch/features/onboarding/welcome_screen.dart';
import 'package:career_switch/features/quiz/presentation/quiz_question_screen.dart';
import 'package:career_switch/features/quiz/presentation/quiz_session.dart';
import 'package:career_switch/router/routes.dart';
import 'package:career_switch/widgets/answer_option.dart';
import 'package:career_switch/widgets/offline_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_auth.dart';
import '../../helpers/test_privacy.dart';
import '../../helpers/test_quiz.dart';
import 'connection_session_test.dart' show FakeConnectionMonitor;

/// With no Wi-Fi or data, the paper plane covers the whole app, whatever
/// screen is open, until the connection returns.
void main() {
  Future<(FakeConnectionMonitor, QuizSession)> open(
    WidgetTester tester, {
    String location = Routes.welcome,
    bool online = true,
    bool signedIn = false,
  }) async {
    final monitor = FakeConnectionMonitor(online: online);
    final quiz = QuizSession.ready(buildTestQuiz());
    await tester.pumpWidget(
      CareerSwitchApp(
        consentSession: decidedConsent(),
        quizSession: quiz,
        connection: monitor,
        authRepository:
            FakeAuthRepository(signedInAs: signedIn ? 'you@example.com' : null),
        initialLocation: location,
      ),
    );
    await tester.pumpAndSettle();
    return (monitor, quiz);
  }

  testWidgets('online: no plane', (tester) async {
    await open(tester);
    expect(find.byType(OfflineView), findsNothing);
    expect(find.text(WelcomeScreen.startQuizLabel), findsOneWidget);
  });

  testWidgets('starting offline covers the app', (tester) async {
    await open(tester, online: false);
    expect(find.byType(OfflineView), findsOneWidget);
    expect(find.text(OnlineGate.title), findsOneWidget);
    expect(find.text(WelcomeScreen.startQuizLabel), findsNothing);
  });

  testWidgets('the quiz pauses offline and carries on, answers kept',
      (tester) async {
    final (monitor, quiz) = await open(tester, location: Routes.quiz(2));
    final question = quiz.quiz!.questions[1];
    await tester.tap(find.byType(AnswerOption).first);
    await tester.pumpAndSettle();

    monitor.set(false);
    await tester.pumpAndSettle();
    expect(find.byType(OfflineView), findsOneWidget);
    expect(find.byKey(QuizQuestionScreen.nextKey), findsNothing);

    monitor.set(true);
    await tester.pumpAndSettle();
    expect(find.byType(OfflineView), findsNothing);
    expect(find.byKey(QuizQuestionScreen.nextKey), findsOneWidget);
    expect(quiz.answers.isAnswered(question), isTrue);
  });

  testWidgets('signed in on Home: the plane shows there too', (tester) async {
    final (monitor, _) =
        await open(tester, location: Routes.home, signedIn: true);
    monitor.set(false);
    await tester.pumpAndSettle();
    expect(find.byType(OfflineView), findsOneWidget);
  });

  testWidgets('"Try again" checks again', (tester) async {
    final (monitor, _) = await open(tester, online: false);
    monitor.online = true;
    await tester.tap(find.text(OnlineGate.retryLabel));
    await tester.pumpAndSettle();
    expect(find.byType(OfflineView), findsNothing);
  });

  testWidgets('Log in keeps what was typed through a drop', (tester) async {
    final (monitor, _) = await open(tester, location: Routes.signIn);
    await tester.enterText(find.byType(TextFormField).first, 'a@b.co');

    monitor.set(false);
    await tester.pumpAndSettle();
    expect(find.text(LogInScreen.title), findsNothing);

    monitor.set(true);
    await tester.pumpAndSettle();
    expect(find.text(LogInScreen.title), findsOneWidget);
    expect(find.text('a@b.co'), findsOneWidget);
  });

  testWidgets('fits at 200% text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await open(tester, online: false);
    expect(tester.takeException(), isNull);
    expect(find.text(OnlineGate.retryLabel), findsOneWidget);
  });
}
