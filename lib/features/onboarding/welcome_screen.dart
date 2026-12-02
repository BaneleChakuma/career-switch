import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_buttons.dart';
import '../quiz/presentation/quiz_session.dart';

/// 01 Welcome, from the clickable prototype (the design reference since
/// #123). No account is needed: "Start the quiz" goes straight to question 1.
///
/// With an unfinished quiz (saved on the phone, or answered earlier in this
/// run), it offers "Continue the quiz" from the next unanswered question,
/// and "Start again" (#121).
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const String brand = 'Career Switch';
  static const String headline = 'Switch into tech, one step at a time.';
  static const String intro =
      'Take a 5-minute quiz, find the tech roles that fit you, and follow a '
      'plan that gets you there.';
  static const String startQuizLabel = 'Start the quiz';
  static const String haveAccountLabel = 'I already have an account';
  static const String noAccountNote = 'No account needed to take the quiz.';
  static const String continueQuizLabel = 'Continue the quiz';
  static const String startAgainLabel = 'Start again';

  /// Above "Continue the quiz": where they'll pick up, and that it's kept
  /// on this phone only (guests have no account).
  static String resumeNote(int step, int total) =>
      "You're on question $step of $total. "
      'Your answers are saved on this phone.';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final session = QuizScope.maybeOf(context);
    final resume = session != null &&
        session.status == QuizLoadStatus.ready &&
        session.hasUnfinishedQuiz;

    return Scaffold(
      body: SafeArea(
        // At large text sizes the content is taller than the screen, so it
        // scrolls. The min-height box keeps the prototype layout (text at
        // the top, buttons at the bottom) when everything fits.
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - 2 * AppSpacing.screenPadding,
              ),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: _Logo(),
                    ),
                    const SizedBox(height: AppSpacing.screenPadding),
                    Text(brand, style: textTheme.labelMedium),
                    const SizedBox(height: AppSpacing.gapSmall),
                    Semantics(
                      header: true,
                      child: Text(headline, style: textTheme.headlineMedium),
                    ),
                    const SizedBox(height: AppSpacing.gapSmall),
                    Text(intro, style: textTheme.bodyMedium),
                    const Spacer(),
                    const SizedBox(height: AppSpacing.screenPadding),
                    if (resume) ...[
                      Text(
                        resumeNote(
                          session.resumeStep,
                          session.quiz!.questions.length,
                        ),
                        style: textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.gapSmall),
                      PrimaryButton(
                        label: continueQuizLabel,
                        onPressed: () =>
                            context.push(Routes.quiz(session.resumeStep)),
                      ),
                      const SizedBox(height: AppSpacing.gapTiny),
                      AppTextButton(
                        label: startAgainLabel,
                        onPressed: () {
                          session.reset();
                          context.push(Routes.quiz(1));
                        },
                      ),
                    ] else
                      PrimaryButton(
                        label: startQuizLabel,
                        onPressed: () => context.push(Routes.quiz(1)),
                      ),
                    const SizedBox(height: AppSpacing.gapSmall),
                    SecondaryButton(
                      label: haveAccountLabel,
                      onPressed: () => context.push(Routes.signIn),
                    ),
                    const SizedBox(height: AppSpacing.gapSmall),
                    Text(
                      noAccountNote,
                      style: textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Teal rounded square with a rising line, as in the prototype. Decorative,
/// so screen readers skip it (the "Career Switch" text names the app).
class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: AppSpacing.logoSize,
        height: AppSpacing.logoSize,
        decoration: BoxDecoration(
          color: AppColors.teal,
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        ),
        child: const Icon(
          Icons.trending_up,
          color: AppColors.onTeal,
          size: AppSpacing.logoIconSize,
        ),
      ),
    );
  }
}
