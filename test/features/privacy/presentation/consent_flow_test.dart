import 'package:career_switch/app.dart';
import 'package:career_switch/features/onboarding/welcome_screen.dart';
import 'package:career_switch/features/pay/data/pay_repository.dart';
import 'package:career_switch/features/pay/presentation/region_session.dart';
import 'package:career_switch/features/privacy/data/consent_store.dart';
import 'package:career_switch/features/privacy/domain/consent.dart';
import 'package:career_switch/features/privacy/presentation/consent_session.dart';
import 'package:career_switch/features/privacy/presentation/consent_sheet.dart';
import 'package:career_switch/features/quiz/presentation/quiz_session.dart';
import 'package:career_switch/router/routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/router.dart';
import '../../../helpers/test_pay.dart';
import '../../../helpers/test_privacy.dart';
import '../../../helpers/test_quiz.dart';

final content = realPrivacyContent();
final sheet = content.analyticsSheet;
final at = DateTime.utc(2027, 1, 12, 9, 30);

Future<InMemoryConsentStore> openWelcome(
  WidgetTester tester, {
  String location = Routes.welcome,
}) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final store = InMemoryConsentStore();
  await tester.pumpWidget(
    CareerSwitchApp(
      initialLocation: location,
      quizSession: QuizSession.ready(buildTestQuiz()),
      regionSession: RegionSession.ready(realPayCopy(), InMemoryRegionStore()),
      consentSession: ConsentSession.ready(content, store, clock: () => at),
    ),
  );
  await tester.pumpAndSettle();
  return store;
}

Future<void> startQuiz(WidgetTester tester) async {
  await tester.tap(find.text(WelcomeScreen.startQuizLabel));
  await tester.pumpAndSettle();
}

void main() {
  group('analytics is asked once, before the quiz', () {
    testWidgets('No thanks records a no, with time and version', (
      tester,
    ) async {
      final store = await openWelcome(tester);
      await startQuiz(tester);
      expect(find.text(sheet.title), findsOneWidget);

      await tester.tap(find.byKey(ConsentSheet.declineKey));
      await tester.pumpAndSettle();
      expect(currentPath(tester), Routes.quiz(1));
      expect(
        store.saved.decisionFor(ConsentPurpose.analytics),
        ConsentDecision(
          granted: false,
          policyVersion: content.policyVersion,
          decidedAt: at,
        ),
      );

      // Not asked a second time.
      await pressAndroidBack(tester);
      await tester.tap(find.text(WelcomeScreen.startQuizLabel));
      await tester.pumpAndSettle();
      expect(find.text(sheet.title), findsNothing);
      expect(currentPath(tester), Routes.quiz(1));
    });

    testWidgets('Yes records a yes', (tester) async {
      final store = await openWelcome(tester);
      await startQuiz(tester);
      await tester.tap(find.byKey(ConsentSheet.acceptKey));
      await tester.pumpAndSettle();
      expect(currentPath(tester), Routes.quiz(1));
      expect(
        store.saved.allows(ConsentPurpose.analytics, content.policyVersion),
        isTrue,
      );
    });

    testWidgets('closing the sheet decides nothing, and the quiz still opens',
        (tester) async {
      final store = await openWelcome(tester);
      await startQuiz(tester);
      await pressAndroidBack(tester);
      expect(currentPath(tester), Routes.quiz(1));
      expect(store.saved.decisionFor(ConsentPurpose.analytics), isNull);
    });

    testWidgets('yes and no are buttons of the same size', (tester) async {
      await openWelcome(tester);
      await startQuiz(tester);
      expect(
        tester.getSize(find.byKey(ConsentSheet.acceptKey)),
        tester.getSize(find.byKey(ConsentSheet.declineKey)),
      );
    });

    testWidgets('the sheet fits at 200% text and links to the policy', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openWelcome(tester);
      await startQuiz(tester);
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

      await tester.ensureVisible(find.text(content.privacyLink));
      await tester.tap(find.text(content.privacyLink));
      await tester.pumpAndSettle();
      expect(find.text(content.policyTitle), findsOneWidget);
    });
  });

  group('the privacy policy', () {
    testWidgets('opens from Welcome and shows every section', (tester) async {
      await openWelcome(tester);
      await tester.ensureVisible(find.text(content.privacyLink));
      await tester.tap(find.text(content.privacyLink));
      await tester.pumpAndSettle();
      expect(currentPath(tester), Routes.privacy);

      for (final section in content.sections) {
        await tester.scrollUntilVisible(
          find.text(section.heading),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(section.heading), findsOneWidget);
      }
    });

    testWidgets('no overflow at 200% text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openWelcome(tester, location: Routes.privacy);
      expect(tester.takeException(), isNull);
    });
  });
}
