import 'package:career_switch/app.dart';
import 'package:career_switch/features/onboarding/welcome_screen.dart';
import 'package:career_switch/features/pay/data/pay_repository.dart';
import 'package:career_switch/features/pay/presentation/region_session.dart';
import 'package:career_switch/features/privacy/data/consent_store.dart';
import 'package:career_switch/features/privacy/domain/consent.dart';
import 'package:career_switch/features/privacy/presentation/consent_session.dart';
import 'package:career_switch/features/privacy/presentation/consent_sheet.dart';
import 'package:career_switch/features/quiz/presentation/quiz_question_screen.dart';
import 'package:career_switch/features/quiz/presentation/quiz_session.dart';
import 'package:career_switch/observability/analytics.dart';
import 'package:career_switch/observability/analytics_event.dart';
import 'package:career_switch/widgets/answer_option.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_pay.dart';
import '../helpers/test_privacy.dart';
import '../helpers/test_quiz.dart';
import '../helpers/test_results.dart';

/// Walks Welcome → quiz → region → Top matches, answering the consent
/// question with [consent], and returns what reached the analytics.
Future<RecordingAnalytics> walkFunnel(
  WidgetTester tester, {
  required bool consent,
}) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final session = ConsentSession.ready(
    realPrivacyContent(),
    InMemoryConsentStore(),
  );
  final sent = RecordingAnalytics();
  final quiz = buildTestQuiz();
  await tester.pumpWidget(
    CareerSwitchApp(
      quizSession: QuizSession.ready(quiz),
      regionSession: RegionSession.ready(realPayCopy(), InMemoryRegionStore()),
      resultsContent: Future.value(realResultsContent()),
      consentSession: session,
      // As main() wires it: PostHog behind the consent check.
      analytics: ConsentedAnalytics(
        sent,
        allowed: () => session.allows(ConsentPurpose.analytics),
      ),
    ),
  );
  await tester.pumpAndSettle();

  await tester.tap(find.text(WelcomeScreen.startQuizLabel));
  await tester.pumpAndSettle();
  await tester.tap(
    find.byKey(consent ? ConsentSheet.acceptKey : ConsentSheet.declineKey),
  );
  await tester.pumpAndSettle();

  for (var i = 0; i < quiz.questions.length; i++) {
    await tester.tap(find.byType(AnswerOption).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(QuizQuestionScreen.nextKey));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text(realPayCopy().regionStep.skipLabel));
  await tester.pumpAndSettle();
  return sent;
}

void main() {
  testWidgets('with consent, the funnel events are sent, ids only', (
    tester,
  ) async {
    final sent = await walkFunnel(tester, consent: true);
    expect(sent.names, [
      'quiz_started',
      'question_answered',
      'question_answered',
      'question_answered',
      'quiz_completed',
      'match_viewed',
    ]);
    expect(sent.events[1].properties, {
      'question_id': 'q1',
      'step': 1,
      'total': 3,
    });
    expect(sent.events.last.properties['top_role'], 'qa');
    for (final AnalyticsEvent event in sent.events) {
      expect(
        isAllowedEvent(event.name, event.properties),
        isTrue,
        reason: event.name,
      );
    }
  });

  testWidgets('without consent, nothing is sent', (tester) async {
    final sent = await walkFunnel(tester, consent: false);
    expect(sent.events, isEmpty);
  });
}
