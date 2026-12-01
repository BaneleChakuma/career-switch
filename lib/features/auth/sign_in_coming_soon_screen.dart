import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_buttons.dart';

/// What testers see at `/sign-in` until real sign-in ships in Sprint 5
/// (#21). It says honestly that sign-in isn't ready and offers the one
/// thing they can do without an account: take the quiz.
///
/// A screen of its own, not a `PlaceholderScreen` option: placeholders are
/// developer scaffolding (Figma frame names, a "Next" chain through the
/// flow), while this is tester-facing copy. Sprint 5 deletes this file and
/// puts the real Log in screen in the same `auth` folder.
class SignInComingSoonScreen extends StatelessWidget {
  const SignInComingSoonScreen({super.key});

  static const String title = 'Sign in';
  static const String message =
      'Signing in arrives in the next update. For now, you can take the '
      'quiz without an account.';
  static const String takeQuizLabel = 'Take the quiz';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      // No title here: the headline below is the title, and repeating it
      // would make TalkBack read "Sign in" twice. The AppBar still gives
      // the 48dp back arrow, which pops to Welcome.
      appBar: AppBar(),
      body: SafeArea(
        // A ListView scrolls, so nothing overflows at 200% text.
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            Semantics(
              header: true,
              child: Text(title, style: textTheme.headlineMedium),
            ),
            const SizedBox(height: AppSpacing.gap),
            Text(message, style: textTheme.bodyLarge),
            const SizedBox(height: AppSpacing.screenPadding),
            PrimaryButton(
              label: takeQuizLabel,
              // Replace (not push) Sign in with question 1, so back from
              // the quiz returns to Welcome instead of to this dead end.
              onPressed: () => context.pushReplacement(Routes.quiz(1)),
            ),
          ],
        ),
      ),
    );
  }
}
