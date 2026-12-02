import 'package:career_switch/app.dart';
import 'package:career_switch/features/onboarding/welcome_screen.dart';
import 'package:career_switch/router/routes.dart';
import 'package:career_switch/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/router.dart';
import '../../helpers/test_privacy.dart';

/// #11: Welcome's buttons lead into the app, without an account.
void main() {
  Future<void> openWelcome(WidgetTester tester) async {
    await tester.pumpWidget(
      CareerSwitchApp(
        consentSession: decidedConsent(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the prototype copy', (tester) async {
    await openWelcome(tester);

    expect(currentPath(tester), Routes.welcome);
    expect(find.text(WelcomeScreen.brand), findsOneWidget);
    expect(find.text(WelcomeScreen.headline), findsOneWidget);
    expect(find.text(WelcomeScreen.intro), findsOneWidget);
    expect(find.text(WelcomeScreen.noAccountNote), findsOneWidget);
    expect(WelcomeScreen.intro, contains('5-minute quiz'));
  });

  testWidgets('no longer promises the old 8-question quiz', (tester) async {
    await openWelcome(tester);

    expect(find.textContaining('8 quick questions'), findsNothing);
  });

  testWidgets('the headline is a heading for screen readers', (tester) async {
    await openWelcome(tester);

    expect(
      tester.getSemantics(find.text(WelcomeScreen.headline)),
      matchesSemantics(label: WelcomeScreen.headline, isHeader: true),
    );
  });

  testWidgets('Start the quiz opens question 1 without an account', (
    tester,
  ) async {
    await openWelcome(tester);

    await tester.tap(find.text(WelcomeScreen.startQuizLabel));
    await tester.pumpAndSettle();
    expect(currentPath(tester), Routes.quiz(1));

    await pressAndroidBack(tester);
    expect(find.text(WelcomeScreen.headline), findsOneWidget);
  });

  testWidgets('I already have an account opens Sign in', (tester) async {
    await openWelcome(tester);

    await tester.tap(find.text(WelcomeScreen.haveAccountLabel));
    await tester.pumpAndSettle();
    expect(currentPath(tester), Routes.signIn);

    await pressAndroidBack(tester);
    expect(find.text(WelcomeScreen.headline), findsOneWidget);
  });

  testWidgets('both buttons are at least 48dp tall', (tester) async {
    await openWelcome(tester);

    for (final label in [
      WelcomeScreen.startQuizLabel,
      WelcomeScreen.haveAccountLabel,
    ]) {
      final button = find.ancestor(
        of: find.text(label),
        matching: find.bySubtype<ButtonStyleButton>(),
      );
      expect(
        tester.getSize(button).height,
        greaterThanOrEqualTo(AppSpacing.minTouchTarget),
        reason: label,
      );
    }
  });
}
