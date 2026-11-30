import 'package:career_switch/app.dart';
import 'package:career_switch/router/app_router.dart';
import 'package:career_switch/router/routes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Presses the Android system back button.
Future<void> pressAndroidBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> tapNext(WidgetTester tester) async {
  await tester.tap(find.text('Next'));
  await tester.pumpAndSettle();
}

/// Each screen's Figma frame name, in the order "Next" walks through them.
final flow = [
  '02 Quiz Q1 – Current job',
  '03 Quiz Q2 – Main tasks',
  for (var step = 3; step <= placeholderQuizLength; step++) 'Quiz Q$step',
  '04 Top matches',
  '05 Role overview',
  '06 Skills check',
  '07 Learning plan',
  '08 Home dashboard',
  '09 Weekly check-in',
];

void main() {
  const welcomeHeadline = 'Switch into tech with a plan';

  testWidgets('Start the quiz opens question 1, and back returns', (
    tester,
  ) async {
    await tester.pumpWidget(const CareerSwitchApp());

    await tester.tap(find.text('Start the quiz'));
    await tester.pumpAndSettle();
    expect(find.text('02 Quiz Q1 – Current job'), findsWidgets);

    await pressAndroidBack(tester);
    expect(find.text(welcomeHeadline), findsOneWidget);
  });

  testWidgets('I already have an account opens sign-in, and back returns', (
    tester,
  ) async {
    await tester.pumpWidget(const CareerSwitchApp());

    await tester.tap(find.text('I already have an account'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsWidgets);

    await pressAndroidBack(tester);
    expect(find.text(welcomeHeadline), findsOneWidget);
  });

  testWidgets('Next walks every screen, and back retraces each step', (
    tester,
  ) async {
    await tester.pumpWidget(const CareerSwitchApp());
    await tester.tap(find.text('Start the quiz'));
    await tester.pumpAndSettle();

    for (final (i, title) in flow.indexed) {
      expect(find.text(title), findsWidgets, reason: 'screen ${i + 1}');
      if (i < flow.length - 1) await tapNext(tester);
    }
    expect(find.text('Next'), findsNothing, reason: 'check-in is the end');

    for (final title in flow.reversed.skip(1)) {
      await pressAndroidBack(tester);
      expect(find.text(title), findsWidgets);
    }
    await pressAndroidBack(tester);
    expect(find.text(welcomeHeadline), findsOneWidget);
  });

  testWidgets('every route opens directly (deep links)', (tester) async {
    final locations = {
      Routes.quiz(1): '02 Quiz Q1 – Current job',
      Routes.matches: '04 Top matches',
      Routes.role(placeholderRoleSlug): '05 Role overview',
      Routes.skills: '06 Skills check',
      Routes.plan: '07 Learning plan',
      Routes.home: '08 Home dashboard',
      Routes.checkIn: '09 Weekly check-in',
      Routes.signIn: 'Sign in',
    };

    for (final MapEntry(key: location, value: title) in locations.entries) {
      await tester.pumpWidget(
        CareerSwitchApp(key: UniqueKey(), initialLocation: location),
      );
      await tester.pumpAndSettle();
      expect(find.text(title), findsWidgets, reason: location);
    }
  });

  testWidgets('an unknown path shows Not found with a way back', (
    tester,
  ) async {
    await tester.pumpWidget(
      const CareerSwitchApp(initialLocation: '/no-such-page'),
    );
    await tester.pumpAndSettle();
    expect(find.text("We couldn't find that page"), findsOneWidget);

    await tester.tap(find.text('Go to the start'));
    await tester.pumpAndSettle();
    expect(find.text(welcomeHeadline), findsOneWidget);
  });

  testWidgets('quiz steps outside 1–$placeholderQuizLength show Not found', (
    tester,
  ) async {
    for (final step in ['0', '${placeholderQuizLength + 1}', 'abc']) {
      await tester.pumpWidget(
        CareerSwitchApp(key: UniqueKey(), initialLocation: '/quiz/$step'),
      );
      await tester.pumpAndSettle();
      expect(
        find.text("We couldn't find that page"),
        findsOneWidget,
        reason: step,
      );
    }
  });
}
