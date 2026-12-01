import 'package:career_switch/app.dart';
import 'package:career_switch/features/auth/sign_in_coming_soon_screen.dart';
import 'package:career_switch/router/routes.dart';
import 'package:career_switch/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

const welcomeHeadline = 'Switch into tech with a plan';

/// The path of the screen on top, such as `/quiz/1`.
///
/// Read from that screen's own [GoRouterState]: after a `push`, go_router
/// leaves `routerDelegate.currentConfiguration.uri` on the base location.
/// Screens below the top one are offstage, and finders skip offstage
/// widgets, so the only [Scaffold] found is the top screen's.
String currentPath(WidgetTester tester) =>
    GoRouterState.of(tester.element(find.byType(Scaffold))).uri.path;

/// Starts on Welcome and taps through to the Sign in screen, the way a
/// tester gets there.
Future<void> openSignIn(WidgetTester tester) async {
  await tester.pumpWidget(const CareerSwitchApp());
  await tester.tap(find.text('I already have an account'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the coming-soon message, not the placeholder text', (
    tester,
  ) async {
    await openSignIn(tester);

    expect(currentPath(tester), Routes.signIn);
    expect(find.text(SignInComingSoonScreen.title), findsOneWidget);
    expect(find.text(SignInComingSoonScreen.message), findsOneWidget);
    expect(find.textContaining('Placeholder'), findsNothing);
  });

  testWidgets('Take the quiz opens question 1, and back returns to Welcome', (
    tester,
  ) async {
    await openSignIn(tester);

    await tester.tap(find.text(SignInComingSoonScreen.takeQuizLabel));
    await tester.pumpAndSettle();
    expect(currentPath(tester), Routes.quiz(1));

    // Sign in was replaced, not stacked under the quiz, so back skips it.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(welcomeHeadline), findsOneWidget);
  });

  testWidgets('Android back returns to Welcome', (tester) async {
    await openSignIn(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(welcomeHeadline), findsOneWidget);
  });

  testWidgets('the back arrow returns to Welcome', (tester) async {
    await openSignIn(tester);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text(welcomeHeadline), findsOneWidget);
  });

  testWidgets('buttons are at least 48dp tall', (tester) async {
    await openSignIn(tester);

    for (final finder in [
      find.byTooltip('Back'),
      find.text(SignInComingSoonScreen.takeQuizLabel),
    ]) {
      final button = find.ancestor(
        of: finder,
        matching: find.byWidgetPredicate(
          (w) => w is ButtonStyleButton || w is IconButton,
        ),
      );
      expect(
        tester.getSize(button.first).height,
        greaterThanOrEqualTo(AppSpacing.minTouchTarget),
      );
    }
  });

  testWidgets('does not overflow at 200% text', (tester) async {
    await pumpInApp(
      tester,
      const SignInComingSoonScreen(),
      textScale: 2,
      scroll: false,
    );
    expect(tester.takeException(), isNull);
    expect(find.text(SignInComingSoonScreen.message), findsOneWidget);
  });
}
