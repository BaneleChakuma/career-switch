import 'package:career_switch/app.dart';
import 'package:career_switch/features/pay/data/pay_repository.dart';
import 'package:career_switch/features/pay/domain/region.dart';
import 'package:career_switch/features/pay/presentation/region_session.dart';
import 'package:career_switch/features/pay/presentation/region_step_screen.dart';
import 'package:career_switch/features/quiz/presentation/quiz_session.dart';
import 'package:career_switch/router/routes.dart';
import 'package:career_switch/widgets/answer_option.dart';
import 'package:career_switch/widgets/app_buttons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/router.dart';
import '../../../helpers/test_pay.dart';
import '../../../helpers/test_quiz.dart';
import '../../../helpers/test_privacy.dart';

final copy = realPayCopy();
final step = copy.regionStep;

/// The app opened on the region step, with an in-memory store.
Future<({InMemoryRegionStore store, QuizSession quiz})> openRegionStep(
  WidgetTester tester, {
  Region? saved,
  String location = Routes.region,
}) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final store = InMemoryRegionStore(saved);
  final quiz = QuizSession.ready(buildTestQuiz());
  await tester.pumpWidget(
    CareerSwitchApp(
      consentSession: decidedConsent(),
      initialLocation: location,
      quizSession: quiz,
      regionSession: RegionSession.ready(copy, store, region: saved),
    ),
  );
  await tester.pumpAndSettle();
  return (store: store, quiz: quiz);
}

Finder option(Region region) =>
    find.widgetWithText(AnswerOption, step.regionLabel(region));

/// Scrolls the list until [finder] is built and on screen. (A ListView only
/// builds what is visible, so `ensureVisible` alone can't find it.)
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    100,
    scrollable: find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

Future<void> tapOption(WidgetTester tester, Region region) async {
  await scrollTo(tester, option(region));
  await tester.pumpAndSettle();
  await tester.tap(option(region));
  await tester.pumpAndSettle();
}

PrimaryButton continueButton(WidgetTester tester) =>
    tester.widget<PrimaryButton>(find.byKey(RegionStepScreen.continueKey));

void main() {
  testWidgets('shows the question, the six areas, the privacy note and Skip',
      (tester) async {
    await openRegionStep(tester);

    expect(find.text(step.title), findsOneWidget);
    expect(find.text(step.intro), findsOneWidget);
    for (final region in Region.values) {
      await scrollTo(tester, option(region));
      expect(option(region), findsOneWidget, reason: region.id);
    }
    await scrollTo(tester, find.text(step.privacyNote));
    expect(find.text(step.privacyNote), findsOneWidget);
    expect(find.text(step.skipLabel), findsOneWidget);
    expect(find.text(step.continueLabel), findsOneWidget);
  });

  testWidgets('Continue waits for a pick, then saves it and opens matches',
      (tester) async {
    final (:store, quiz: _) = await openRegionStep(tester);
    expect(continueButton(tester).onPressed, isNull);

    await tapOption(tester, Region.westernCape);
    expect(
      tester.widget<AnswerOption>(option(Region.westernCape)).selected,
      isTrue,
    );
    expect(store.saved, isNull, reason: 'nothing is saved until Continue');

    await tester.tap(find.byKey(RegionStepScreen.continueKey));
    await tester.pumpAndSettle();
    expect(store.saved, Region.westernCape);
    expect(currentPath(tester), Routes.matches);
  });

  testWidgets('picking again moves the selection', (tester) async {
    await openRegionStep(tester);
    await tapOption(tester, Region.gauteng);
    await tapOption(tester, Region.remote);

    expect(tester.widget<AnswerOption>(option(Region.gauteng)).selected, false);
    expect(tester.widget<AnswerOption>(option(Region.remote)).selected, true);
  });

  testWidgets(
      'Skip saves nothing (and forgets an old pick), then opens '
      'matches', (tester) async {
    final (:store, quiz: _) = await openRegionStep(
      tester,
      saved: Region.gauteng,
    );

    await tester.tap(find.text(step.skipLabel));
    await tester.pumpAndSettle();
    expect(store.saved, isNull);
    expect(currentPath(tester), Routes.matches);
  });

  testWidgets('a saved region is already picked', (tester) async {
    await openRegionStep(tester, saved: Region.kwazuluNatal);
    expect(
      tester.widget<AnswerOption>(option(Region.kwazuluNatal)).selected,
      isTrue,
    );
    expect(continueButton(tester).onPressed, isNotNull);
  });

  testWidgets('Change (edit mode) says Save and goes back where it came from',
      (tester) async {
    final (:store, quiz: _) = await openRegionStep(
      tester,
      saved: Region.gauteng,
      location: Routes.matches,
    );
    final context = tester.element(find.byType(Scaffold));
    GoRouter.of(context).push(Routes.regionEdit);
    await tester.pumpAndSettle();

    expect(find.text(step.saveLabel), findsOneWidget);
    await tapOption(tester, Region.otherSa);
    await tester.tap(find.byKey(RegionStepScreen.continueKey));
    await tester.pumpAndSettle();

    expect(store.saved, Region.otherSa);
    expect(currentPath(tester), Routes.matches);
    await pressAndroidBack(tester);
    expect(
      find.text(step.title),
      findsNothing,
      reason: 'Save popped the step, so back does not return to it',
    );
  });

  testWidgets('the region is not a quiz answer and never touches scoring',
      (tester) async {
    final (store: _, :quiz) = await openRegionStep(tester);
    final before = quiz.answers;

    await tapOption(tester, Region.gauteng);
    await tester.tap(find.byKey(RegionStepScreen.continueKey));
    await tester.pumpAndSettle();

    expect(identical(quiz.answers, before), isTrue);
    expect(quiz.answers.answeredCount, 0);
  });

  group('accessibility', () {
    testWidgets('options say their name and whether they are picked',
        (tester) async {
      final handle = tester.ensureSemantics();
      await openRegionStep(tester, saved: Region.gauteng);

      expect(
        tester.getSemantics(option(Region.gauteng)),
        matchesSemantics(
          label: 'Gauteng',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          hasTapAction: true,
          isFocusable: true,
          hasFocusAction: true,
        ),
      );
      expect(
        find.bySemanticsLabel(step.title),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(find.text(step.title)),
        matchesSemantics(label: step.title, isHeader: true),
      );
      handle.dispose();
    });

    testWidgets('every tap target is at least 48dp tall', (tester) async {
      await openRegionStep(tester);
      final targets = [
        for (final region in Region.values) option(region),
        find.byKey(RegionStepScreen.continueKey),
        find.byKey(RegionStepScreen.skipKey),
      ];
      for (final target in targets) {
        if (target.evaluate().isEmpty) await scrollTo(tester, target);
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        expect(
          tester.getSize(target).height,
          greaterThanOrEqualTo(48),
          reason: '$target',
        );
      }
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    });

    testWidgets('no overflow at 200% text, and every option can be reached',
        (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openRegionStep(tester);
      expect(tester.takeException(), isNull);

      await tapOption(tester, Region.notSure);
      await scrollTo(tester, find.text(step.privacyNote));
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(RegionStepScreen.continueKey));
      await tester.pumpAndSettle();
      expect(currentPath(tester), Routes.matches);
    });
  });
}
