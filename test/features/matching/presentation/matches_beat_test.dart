import 'package:career_switch/app.dart';
import 'package:career_switch/features/matching/presentation/top_matches_screen.dart';
import 'package:career_switch/features/pay/data/pay_repository.dart';
import 'package:career_switch/features/pay/presentation/region_session.dart';
import 'package:career_switch/features/quiz/presentation/quiz_session.dart';
import 'package:career_switch/router/routes.dart';
import 'package:career_switch/features/matching/domain/match_scorer.dart';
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

  testWidgets('one whole shuffle plays, then the matches show', (tester) async {
    await open(tester);
    await tester.pump();
    expect(find.byType(MatchingShuffle), findsOneWidget);
    expect(find.text(TopMatchesScreen.findingLabel), findsOneWidget);

    // Just before the shuffle ends, the cards are still there.
    await tester.pump(
      MatchingShuffle.cycle - const Duration(milliseconds: 100),
    );
    expect(find.byType(MatchingShuffle), findsOneWidget);

    // The shuffle starts on the frame after it appears: one frame more.
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.byType(MatchingShuffle), findsNothing);
    expect(find.text('Data Analyst'), findsOneWidget);
  });

  testWidgets('the cards carry the fit labels, but no role names',
      (tester) async {
    await open(tester);
    await tester.pump();
    final copy = realResultsContent().copy;
    final shuffle = find.byType(MatchingShuffle);
    for (final fit in MatchFit.values) {
      expect(
        find.descendant(of: shuffle, matching: find.text(copy.fitLabel(fit))),
        findsOneWidget,
      );
    }
    expect(find.text('Data Analyst'), findsNothing);
  });

  testWidgets('with animations removed, the matches show at once',
      (tester) async {
    await open(tester, removeAnimations: true);
    await tester.pump();
    expect(find.byType(MatchingShuffle), findsNothing);
    expect(find.text('Data Analyst'), findsOneWidget);
  });
}
