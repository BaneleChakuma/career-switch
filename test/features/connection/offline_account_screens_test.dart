import 'package:career_switch/app.dart';
import 'package:career_switch/features/auth/presentation/log_in_screen.dart';
import 'package:career_switch/features/connection/presentation/offline_banner.dart';
import 'package:career_switch/features/connection/presentation/online_gate.dart';
import 'package:career_switch/features/onboarding/welcome_screen.dart';
import 'package:career_switch/features/quiz/presentation/quiz_question_screen.dart';
import 'package:career_switch/features/quiz/presentation/quiz_session.dart';
import 'package:career_switch/router/routes.dart';
import 'package:career_switch/widgets/offline_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_auth.dart';
import '../../helpers/test_privacy.dart';
import '../../helpers/test_quiz.dart';
import 'connection_session_test.dart' show FakeConnectionMonitor;

/// With no Wi-Fi or data, the screens that need the internet show the
/// paper plane; the quiz still works.
void main() {
  Future<FakeConnectionMonitor> open(
    WidgetTester tester,
    String location,
  ) async {
    final monitor = FakeConnectionMonitor(online: false);
    await tester.pumpWidget(
      CareerSwitchApp(
        consentSession: decidedConsent(),
        quizSession: QuizSession.ready(buildTestQuiz()),
        connection: monitor,
        initialLocation: location,
      ),
    );
    await tester.pumpAndSettle();
    return monitor;
  }

  testWidgets('Log in shows the paper plane, with the back arrow',
      (tester) async {
    await open(tester, Routes.welcome);
    await tester.tap(find.text(WelcomeScreen.haveAccountLabel));
    await tester.pumpAndSettle();
    expect(find.byType(OfflineView), findsOneWidget);
    expect(find.text(OnlineGate.title), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
  });

  testWidgets('Sign up shows the paper plane', (tester) async {
    await open(tester, Routes.signUp);
    expect(find.byType(OfflineView), findsOneWidget);
  });

  testWidgets('Log in comes back, with what was typed, when data returns',
      (tester) async {
    final monitor = FakeConnectionMonitor();
    await tester.pumpWidget(
      CareerSwitchApp(
        consentSession: decidedConsent(),
        connection: monitor,
        initialLocation: Routes.signIn,
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'a@b.co');

    monitor.set(false);
    await tester.pumpAndSettle();
    expect(find.text(LogInScreen.title), findsNothing);

    monitor.set(true);
    await tester.pumpAndSettle();
    expect(find.text(LogInScreen.title), findsOneWidget);
    expect(find.text('a@b.co'), findsOneWidget);
  });

  testWidgets('the quiz still works offline', (tester) async {
    await open(tester, Routes.welcome);
    await tester.tap(find.text(WelcomeScreen.startQuizLabel));
    await tester.pumpAndSettle();
    expect(find.byType(OfflineView), findsNothing);
    expect(find.byKey(QuizQuestionScreen.nextKey), findsOneWidget);
  });

  testWidgets('signed in on Home: the banner says the phone is offline',
      (tester) async {
    final monitor = FakeConnectionMonitor();
    await tester.pumpWidget(
      CareerSwitchApp(
        consentSession: decidedConsent(),
        quizSession: QuizSession.ready(buildTestQuiz()),
        connection: monitor,
        authRepository: FakeAuthRepository(signedInAs: 'you@example.com'),
        initialLocation: Routes.home,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(OfflineBanner.offlineMessage), findsNothing);

    monitor.set(false);
    await tester.pumpAndSettle();
    expect(find.text(OfflineBanner.offlineMessage), findsOneWidget);
  });
}
