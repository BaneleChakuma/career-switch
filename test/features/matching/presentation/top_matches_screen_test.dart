import 'dart:io';

import 'package:career_switch/app.dart';
import 'package:career_switch/features/privacy/data/consent_store.dart';
import 'package:career_switch/features/privacy/domain/consent.dart';
import 'package:career_switch/features/privacy/presentation/consent_session.dart';
import 'package:career_switch/features/privacy/presentation/consent_sheet.dart';
import 'package:career_switch/features/matching/domain/match_results.dart';
import 'package:career_switch/features/matching/domain/match_scorer.dart';
import 'package:career_switch/features/matching/presentation/top_matches_screen.dart';
import 'package:career_switch/features/pay/data/pay_repository.dart';
import 'package:career_switch/features/pay/domain/region.dart';
import 'package:career_switch/features/pay/presentation/region_session.dart';
import 'package:career_switch/features/pay/presentation/region_step_screen.dart';
import 'package:career_switch/features/quiz/data/quiz_repository.dart';
import 'package:career_switch/features/quiz/domain/quiz_parser.dart';
import 'package:career_switch/features/quiz/presentation/quiz_session.dart';
import 'package:career_switch/router/routes.dart';
import 'package:career_switch/widgets/answer_option.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/router.dart';
import '../../../helpers/test_pay.dart';
import '../../../helpers/test_results.dart';
import '../../../helpers/test_privacy.dart';

final payCopy = realPayCopy();
final pay = payCopy.pay;
final results = realResultsContent();
final copy = results.copy;
final realQuiz = parseQuiz(File(quizAssetPath).readAsStringSync());

/// Ayanda the bookkeeper (see the persona tests): Data Analyst comes first.
const dataPerson = [
  'q01_b', 'q02_a', 'q03_b', 'q04_b', 'q05_b', 'q07_a', 'q13_b', //
  'q14_a', 'q15_b', 'q16_b', 'q17_c', 'q21_e', 'q31_d',
];

/// Opens Top matches with the real quiz answered with [picks].
Future<QuizSession> openMatches(
  WidgetTester tester, {
  List<String> picks = dataPerson,
  Region? region,
  bool tall = false,
  ConsentSession? consent,
}) async {
  // tall: every row is built at once, so lists can be checked whole.
  tester.view.physicalSize = Size(360, tall ? 5000 : 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final session = QuizSession.ready(realQuiz);
  for (final id in picks) {
    session.pick(realQuiz.questions.firstWhere((q) => q.hasOption(id)), id);
  }
  await tester.pumpWidget(
    CareerSwitchApp(
      consentSession: consent ?? decidedConsent(),
      initialLocation: Routes.matches,
      quizSession: session,
      regionSession: RegionSession.ready(
        payCopy,
        InMemoryRegionStore(region),
        region: region,
      ),
      resultsContent: Future.value(results),
    ),
  );
  await tester.pumpAndSettle();
  return session;
}

Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.pumpAndSettle();
}

/// The card (an InkWell inside AppCard) that shows [name].
Finder cardOf(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(InkWell)).first;

void main() {
  testWidgets('the top 3 show in order with their fit labels', (tester) async {
    await openMatches(tester, tall: true);

    expect(find.text(copy.title), findsOneWidget);
    expect(find.text('Data Analyst'), findsOneWidget);
    final best = tester.getTopLeft(find.text(copy.fitLabel(MatchFit.best))).dy;
    final strong =
        tester.getTopLeft(find.text(copy.fitLabel(MatchFit.strong))).dy;
    expect(best, lessThan(strong));
    // Data Analyst carries Best fit.
    expect(
      find.descendant(
        of: cardOf('Data Analyst'),
        matching: find.text(copy.fitLabel(MatchFit.best)),
      ),
      findsOneWidget,
    );
    await scrollTo(tester, find.text(copy.fitLabel(MatchFit.worthExploring)));
    expect(find.text(copy.fitLabel(MatchFit.worthExploring)), findsOneWidget);
    expect(find.textContaining('%'), findsNothing, reason: 'no match %');
  });

  testWidgets('a sourced role shows its range, sources, note and disclaimer', (
    tester,
  ) async {
    await openMatches(tester);
    final card = cardOf('Data Analyst');

    Finder inCard(String text) =>
        find.descendant(of: card, matching: find.text(text));
    expect(
      inCard('Typical starting pay: about R12,500–R17,500 a month'),
      findsOneWidget,
    );
    expect(inCard('Checked Dec 2026 · PayScale, Indeed'), findsOneWidget);
    expect(inCard(pay.nationalFallbackNote), findsOneWidget);
    expect(inCard(pay.disclaimer), findsOneWidget);
    expect(inCard(pay.comingSoon), findsNothing);
  });

  testWidgets('a role not sourced yet says so, with no number', (
    tester,
  ) async {
    // QA (not sourced) comes first for Thandi-like answers.
    await openMatches(
      tester,
      picks: ['q06_a', 'q13_a', 'q15_a', 'q16_a', 'q17_a', 'q19_b', 'q23_a'],
    );
    final card = cardOf('QA Tester');
    expect(
      find.descendant(of: card, matching: find.text(pay.comingSoon)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.textContaining('R1')),
      findsNothing,
    );
  });

  testWidgets('the pay lines are read as one piece', (tester) async {
    final semantics = tester.ensureSemantics();
    await openMatches(tester);
    expect(
      find.bySemanticsLabel(
        RegExp(r'Typical starting pay: about R12,500–R17,500 a month\n'
            r'Checked Dec 2026'),
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('each top card says which of my answers pointed there', (
    tester,
  ) async {
    final session = await openMatches(tester);
    final expected = buildMatchResults(
      quiz: realQuiz,
      answers: session.answers,
      catalogue: results.catalogue,
    );
    final data = expected.reasonsFor('data');
    expect(data, isNotEmpty);
    expect(
      find.descendant(
        of: cardOf('Data Analyst'),
        matching: find.text(copy.whyLine(data)),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a match with no clear reason says so', (tester) async {
    // A single answer that only points at QA: the other two top roles
    // have no reason to quote.
    await openMatches(tester, picks: ['q06_a'], tall: true);
    expect(find.text(copy.fewAnswers), findsNWidgets(2));
  });

  testWidgets('tapping a match card opens that role', (tester) async {
    await openMatches(tester);
    await tester.tap(find.text('Data Analyst'));
    await tester.pumpAndSettle();
    expect(currentPath(tester), Routes.role('data'));

    await pressAndroidBack(tester);
    expect(find.text(copy.title), findsOneWidget);
  });

  group('Start this plan asks before saving anything (#18)', () {
    final sheet = realPrivacyContent().saveSheet;

    testWidgets('agreeing records it and opens sign-up', (tester) async {
      final store = InMemoryConsentStore();
      await openMatches(
        tester,
        tall: true,
        consent: decidedConsent(store: store, decided: const {}),
      );
      await tester.tap(find.text(copy.startPlan).first);
      await tester.pumpAndSettle();
      expect(find.text(sheet.title), findsOneWidget);
      expect(find.textContaining('London, UK'), findsOneWidget);

      await tester.tap(find.byKey(ConsentSheet.acceptKey));
      await tester.pumpAndSettle();
      expect(currentPath(tester), Routes.signUp);
      final decision = store.saved.decisionFor(ConsentPurpose.saveData)!;
      expect(decision.granted, isTrue);
      expect(decision.policyVersion, realPrivacyContent().policyVersion);
    });

    testWidgets('Not now keeps results on the phone, and asks again later', (
      tester,
    ) async {
      final store = InMemoryConsentStore();
      await openMatches(
        tester,
        tall: true,
        consent: decidedConsent(store: store, decided: const {}),
      );
      await tester.tap(find.text(copy.startPlan).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ConsentSheet.declineKey));
      await tester.pumpAndSettle();

      expect(currentPath(tester), Routes.matches);
      expect(find.text(sheet.declined!), findsOneWidget);
      expect(
        store.saved.decisionFor(ConsentPurpose.saveData)!.granted,
        isFalse,
      );

      // Tapping the button again is a new request, so it asks again.
      await tester.tap(find.text(copy.startPlan).first);
      await tester.pumpAndSettle();
      expect(find.text(sheet.title), findsOneWidget);
    });

    testWidgets('closing the sheet decides nothing', (tester) async {
      final store = InMemoryConsentStore();
      await openMatches(
        tester,
        tall: true,
        consent: decidedConsent(store: store, decided: const {}),
      );
      await tester.tap(find.text(copy.startPlan).first);
      await tester.pumpAndSettle();
      await pressAndroidBack(tester);
      expect(currentPath(tester), Routes.matches);
      expect(store.saved.decisionFor(ConsentPurpose.saveData), isNull);
      expect(find.text(sheet.declined!), findsNothing);
    });

    testWidgets('once agreed, it goes straight to sign-up', (tester) async {
      await openMatches(
        tester,
        tall: true,
        consent: decidedConsent(decided: {ConsentPurpose.saveData: true}),
      );
      await tester.tap(find.text(copy.startPlan).first);
      await tester.pumpAndSettle();
      expect(currentPath(tester), Routes.signUp);
    });
  });

  testWidgets('See all roles lists the other 7 roles, and hides them again', (
    tester,
  ) async {
    await openMatches(tester, tall: true);
    expect(find.text('AI Trainer / Data Annotator'), findsNothing);

    await tester.tap(find.byKey(TopMatchesScreen.seeAllKey));
    await tester.pumpAndSettle();
    expect(find.text(copy.seeFewer), findsOneWidget);
    // Every core role is now on the screen once, top 3 included.
    for (final role in realQuiz.roles) {
      expect(find.text(role.name), findsOneWidget, reason: role.name);
    }

    await tester.tap(find.byKey(TopMatchesScreen.seeAllKey));
    await tester.pumpAndSettle();
    expect(find.text(copy.seeAll), findsOneWidget);
    expect(find.text('AI Trainer / Data Annotator'), findsNothing);
  });

  testWidgets('also worth a look shows related explore roles', (tester) async {
    final session = await openMatches(tester, tall: true);
    final expected = buildMatchResults(
      quiz: realQuiz,
      answers: session.answers,
      catalogue: results.catalogue,
    ).alsoWorthALook;
    expect(expected, isNotEmpty);

    expect(find.text(copy.alsoWorthALook), findsOneWidget);
    for (final role in expected) {
      final card = cardOf(role.name);
      expect(
        find.descendant(of: card, matching: find.text(pay.comingSoon)),
        findsOneWidget,
        reason: '${role.name} is not sourced yet',
      );
    }

    await tester.tap(find.text(expected.first.name));
    await tester.pumpAndSettle();
    expect(currentPath(tester), Routes.role(expected.first.id));
  });

  group('the tip', () {
    testWidgets('mostly my workplace: try a taster first', (tester) async {
      await openMatches(tester, picks: [...dataPerson, 'q02_c']);
      expect(find.text(copy.tips.first.text), findsOneWidget);
    });

    testWidgets('mainly escaping: move towards something', (tester) async {
      await openMatches(tester, picks: [...dataPerson, 'q01_a']);
      expect(find.text(copy.tips[1].text), findsOneWidget);
    });

    testWidgets('otherwise the default tip', (tester) async {
      await openMatches(tester);
      expect(find.text(copy.defaultTip), findsOneWidget);
    });
  });

  testWidgets('Retake the quiz clears the answers and starts again', (
    tester,
  ) async {
    final session = await openMatches(tester);
    await scrollTo(tester, find.byKey(TopMatchesScreen.retakeKey));
    await tester.tap(find.byKey(TopMatchesScreen.retakeKey));
    await tester.pumpAndSettle();

    expect(session.answers.answeredCount, 0);
    expect(currentPath(tester), Routes.quiz(1));
  });

  testWidgets('Change opens the region step; the new region shows on return',
      (tester) async {
    await openMatches(tester);
    expect(find.text(pay.noRegion), findsOneWidget);

    await tester.tap(find.text(pay.changeRegion));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(
        AnswerOption,
        payCopy.regionStep.regionLabel(Region.gauteng),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(RegionStepScreen.continueKey));
    await tester.pumpAndSettle();

    expect(find.text(copy.title), findsOneWidget);
    expect(find.text(pay.regionLine('Gauteng')), findsOneWidget);
    // No Gauteng data yet, so the national range shows with its note.
    expect(find.text(pay.nationalFallbackNote), findsWidgets);
  });

  testWidgets('opened before any answer: no results, and a way to the quiz', (
    tester,
  ) async {
    await openMatches(tester, picks: []);
    expect(find.text(copy.noResultsTitle), findsOneWidget);
    await tester.tap(find.text(copy.noResultsAction));
    await tester.pumpAndSettle();
    expect(currentPath(tester), Routes.quiz(1));
  });

  testWidgets('every control is at least 48dp', (tester) async {
    await openMatches(tester);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  });

  testWidgets('no overflow at 200% text, down to Retake', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openMatches(tester);
    expect(tester.takeException(), isNull);

    await scrollTo(tester, find.byKey(TopMatchesScreen.seeAllKey));
    await tester.tap(find.byKey(TopMatchesScreen.seeAllKey));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.byKey(TopMatchesScreen.retakeKey));
    expect(tester.takeException(), isNull);
  });
}
