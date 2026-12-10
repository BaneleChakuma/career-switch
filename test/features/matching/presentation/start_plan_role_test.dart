import 'package:career_switch/app.dart';
import 'package:career_switch/features/matching/data/chosen_role_store.dart';
import 'package:career_switch/features/matching/presentation/chosen_role_session.dart';
import 'package:career_switch/features/pay/data/pay_repository.dart';
import 'package:career_switch/features/pay/presentation/region_session.dart';
import 'package:career_switch/features/privacy/domain/consent.dart';
import 'package:career_switch/features/profile/profile_screen.dart';
import 'package:career_switch/features/quiz/presentation/quiz_session.dart';
import 'package:career_switch/router/routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/test_auth.dart';
import '../../../helpers/test_pay.dart';
import '../../../helpers/test_privacy.dart';
import '../../../helpers/test_results.dart';
import 'top_matches_screen_test.dart' show dataPerson, realQuiz;

/// #23: "Start this plan" makes that role the target role on Profile.
void main() {
  testWidgets('signed in: Start this plan saves the role and Profile shows it',
      (tester) async {
    tester.view.physicalSize = const Size(360, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final quiz = QuizSession.ready(realQuiz);
    for (final id in dataPerson) {
      quiz.pick(realQuiz.questions.firstWhere((q) => q.hasOption(id)), id);
    }
    final store = InMemoryChosenRoleStore();
    final results = realResultsContent();
    await tester.pumpWidget(
      CareerSwitchApp(
        consentSession: decidedConsent(
          decided: const {
            ConsentPurpose.analytics: false,
            ConsentPurpose.saveData: true,
          },
        ),
        initialLocation: Routes.matches,
        quizSession: quiz,
        regionSession: RegionSession.ready(
          realPayCopy(),
          InMemoryRegionStore(),
        ),
        chosenRoleSession: ChosenRoleSession(store),
        resultsContent: Future.value(results),
        authRepository: FakeAuthRepository(signedInAs: 'you@example.com'),
      ),
    );
    await tester.pumpAndSettle();

    // The first card is the best fit: Data Analyst for this person.
    await tester.tap(find.text(results.copy.startPlan).first);
    await tester.pumpAndSettle();
    expect(store.saved, 'data');
    final router = GoRouter.of(tester.element(find.byType(Navigator).first));
    expect(
      router.routerDelegate.currentConfiguration.last.matchedLocation,
      Routes.plan,
    );

    router.go(Routes.profile);
    await tester.pumpAndSettle();
    expect(find.text(ProfileScreen.targetRole), findsOneWidget);
    expect(find.text('Data Analyst'), findsOneWidget);
  });
}
