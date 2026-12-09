import 'package:career_switch/app.dart';
import 'package:career_switch/features/matching/presentation/top_matches_screen.dart';
import 'package:career_switch/features/pay/data/pay_repository.dart';
import 'package:career_switch/features/pay/presentation/region_session.dart';
import 'package:career_switch/features/quiz/presentation/quiz_session.dart';
import 'package:career_switch/router/routes.dart';
import 'package:career_switch/theme/app_theme.dart';
import 'package:career_switch/widgets/matching_shuffle.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/test_pay.dart';
import '../../../helpers/test_privacy.dart';
import '../../../helpers/test_results.dart';
import 'top_matches_screen_test.dart' show dataPerson, realQuiz;

/// Top matches opens on the shuffling cards on purpose, for one shuffle,
/// even though everything it needs is already loaded.
void main() {
  Future<void> open(WidgetTester tester, {bool removeAnimations = false}) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: removeAnimations);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    final session = QuizSession.ready(realQuiz);
    for (final id in dataPerson) {
      session.pick(realQuiz.questions.firstWhere((q) => q.hasOption(id)), id);
    }
    return tester.pumpWidget(
      CareerSwitchApp(
        consentSession: decidedConsent(),
        initialLocation: Routes.matches,
        quizSession: session,
        regionSession: RegionSession.ready(
          realPayCopy(),
          InMemoryRegionStore(null),
        ),
        resultsContent: Future.value(realResultsContent()),
      ),
    );
  }

  testWidgets('the cards shuffle for the whole beat, then the matches show',
      (tester) async {
    await open(tester);
    await tester.pump();
    expect(find.byType(MatchingShuffle), findsOneWidget);
    expect(find.text(TopMatchesScreen.findingLabel), findsOneWidget);
    expect(find.text('Data Analyst'), findsNothing);

    await tester.pump(
      AppDurations.matchesBeat - const Duration(milliseconds: 100),
    );
    expect(find.byType(MatchingShuffle), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(find.byType(MatchingShuffle), findsNothing);
    expect(find.text('Data Analyst'), findsOneWidget);
  });

  testWidgets('with animations removed, the matches show at once',
      (tester) async {
    await open(tester, removeAnimations: true);
    await tester.pump();
    expect(find.byType(MatchingShuffle), findsNothing);
    expect(find.text('Data Analyst'), findsOneWidget);
  });
}
