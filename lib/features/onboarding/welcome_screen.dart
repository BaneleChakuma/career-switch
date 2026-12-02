import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_buttons.dart';
import '../../observability/analytics.dart';
import '../../observability/analytics_event.dart';
import '../privacy/domain/consent.dart';
import '../privacy/presentation/consent_session.dart';
import '../privacy/presentation/consent_sheet.dart';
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

  /// The dialog "Start again" opens first, so one tap can't delete answers.
  static const String confirmTitle = 'Start the quiz again?';
  static const String confirmMessage = 'Your saved answers will be deleted.';
  static const String cancelLabel = 'Cancel';

  /// Above "Continue the quiz": where they'll pick up, and that it's kept
  /// on this phone only (guests have no account).
  static String resumeNote(int step, int total) =>
      "You're on question $step of $total. "
      'Your answers are saved on this phone.';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final session = QuizScope.maybeOf(context);
    final privacyLink = ConsentScope.maybeOf(context)?.content?.privacyLink;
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
                        onPressed: () => _openQuiz(
                          context,
                          Routes.quizResumed(session.resumeStep),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.gapTiny),
                      AppTextButton(
                        label: startAgainLabel,
                        onPressed: () => _startAgain(context, session),
                      ),
                    ] else
                      PrimaryButton(
                        label: startQuizLabel,
                        onPressed: () => _openQuiz(context, Routes.quiz(1)),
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
                    if (privacyLink != null)
                      AppTextButton(
                        label: privacyLink,
                        onPressed: () => context.push(Routes.privacy),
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

/// Asks before deleting the saved answers. Cancel (or Back) keeps them.
Future<void> _startAgain(BuildContext context, QuizSession session) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => const _StartAgainDialog(),
  );
  if (confirmed != true || !context.mounted) return;
  session.reset();
  await _openQuiz(context, Routes.quiz(1));
}

/// Asks once whether anonymous usage data may be sent (#18), so the quiz
/// funnel (#19) only ever counts people who said yes. The quiz opens
/// whatever the answer.
Future<void> _openQuiz(BuildContext context, String location) async {
  await askConsent(context, ConsentPurpose.analytics);
  if (!context.mounted) return;
  // After the question, so a fresh "yes" counts this start.
  AnalyticsScope.of(context).capture(
    AnalyticsEvent.quizStarted(resumed: location.contains(Routes.resumedParam)),
  );
  await context.push(location);
}

class _StartAgainDialog extends StatelessWidget {
  const _StartAgainDialog();

  @override
  Widget build(BuildContext context) {
    // At least 48dp tall, like every other touch target.
    final buttonStyle = TextButton.styleFrom(
      foregroundColor: AppColors.teal,
      minimumSize: const Size(
        AppSpacing.minTouchTarget,
        AppSpacing.minTouchTarget,
      ),
      textStyle: Theme.of(context).textTheme.labelLarge,
    );

    return AlertDialog(
      // TalkBack announces the dialog by its question, not just "Alert".
      semanticLabel: WelcomeScreen.confirmTitle,
      // Scrolls instead of overflowing at large text sizes.
      scrollable: true,
      title: const Text(WelcomeScreen.confirmTitle),
      content: const Text(WelcomeScreen.confirmMessage),
      actions: [
        TextButton(
          style: buttonStyle,
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(WelcomeScreen.cancelLabel),
        ),
        TextButton(
          style: buttonStyle,
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text(WelcomeScreen.startAgainLabel),
        ),
      ],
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
