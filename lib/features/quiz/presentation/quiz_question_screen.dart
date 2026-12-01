import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../router/routes.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/answer_option.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/progress_bar.dart';
import '../../errors/not_found_screen.dart';
import '../domain/quiz.dart';
import 'quiz_session.dart';

/// One quiz question per screen, at `/quiz/:step` (counting from 1).
///
/// Each step is its own route, pushed on top of the last, so Android back
/// and the back arrow return to the previous question. Answers live in the
/// app's [QuizSession], so they are still selected after going back.
/// All wording comes from the quiz content; only the controls' labels are
/// here.
class QuizQuestionScreen extends StatefulWidget {
  const QuizQuestionScreen({super.key, required this.step});

  /// Question number, counting from 1.
  final int step;

  static const String nextLabel = 'Next';
  static const String pickToContinueLabel = 'Pick an answer to continue';
  static const String loadingLabel = 'Loading the quiz';
  static const String loadFailedMessage =
      "Sorry, the quiz couldn't load. Please try again later.";
  static const String goToStartLabel = 'Go to the start';

  /// On the Next button, so tests can find it whatever its label says.
  static const Key nextKey = Key('quiz-next');

  static String progressLabel(int step, int total) =>
      'Question $step of $total';

  /// Shown under a multi question, unless every option may be picked.
  static String pickUpToLabel(int max) => 'Pick up to $max';
  static const String pickAnyLabel = 'Pick as many as you like';

  /// Shown when someone tries to pick past a multi question's max.
  static String maxReachedMessage(int max) =>
      'You can pick up to $max. Untick one to choose another.';

  @override
  State<QuizQuestionScreen> createState() => _QuizQuestionScreenState();
}

class _QuizQuestionScreenState extends State<QuizQuestionScreen> {
  /// True right after a refused pick on a full multi question.
  bool _maxReached = false;

  void _onTap(QuizSession session, QuizQuestion question, String optionId) {
    final picked = session.pick(question, optionId);
    setState(() => _maxReached = !picked);
  }

  void _onNext(Quiz quiz) {
    final isLast = widget.step == quiz.questions.length;
    // TODO(#15, #16): the end of the quiz is a placeholder until scoring
    // and the matches screen exist.
    context.push(isLast ? Routes.matches : Routes.quiz(widget.step + 1));
  }

  @override
  Widget build(BuildContext context) {
    final session = QuizScope.of(context);

    switch (session.status) {
      case QuizLoadStatus.loading:
        return const Scaffold(
          body: Center(
            child: CircularProgressIndicator(
              semanticsLabel: QuizQuestionScreen.loadingLabel,
            ),
          ),
        );
      case QuizLoadStatus.failed:
        return const _LoadFailed();
      case QuizLoadStatus.ready:
        break;
    }

    final quiz = session.quiz!;
    final total = quiz.questions.length;
    if (widget.step < 1 || widget.step > total) return const NotFoundScreen();

    final question = quiz.questions[widget.step - 1];
    final answers = session.answers;
    final answered = answers.isAnswered(question);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        // A ListView scrolls, so long questions at 200% text never overflow.
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            0,
            AppSpacing.screenPadding,
            AppSpacing.screenPadding,
          ),
          children: [
            Text(
              quiz.sectionOf(question).title,
              style: textTheme.labelMedium,
            ),
            const SizedBox(height: AppSpacing.gapTiny),
            ProgressBar(
              value: widget.step / total,
              label: QuizQuestionScreen.progressLabel(widget.step, total),
            ),
            const SizedBox(height: AppSpacing.screenPadding),
            Semantics(
              header: true,
              child: Text(question.text, style: textTheme.headlineSmall),
            ),
            ..._helperLine(question, textTheme),
            const SizedBox(height: AppSpacing.gap),
            for (final option in question.options) ...[
              AnswerOption(
                label: option.label,
                selected: answers.isSelected(question.id, option.id),
                onTap: () => _onTap(session, question, option.id),
              ),
              const SizedBox(height: AppSpacing.gapSmall),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(AppSpacing.screenPadding),
        child: PrimaryButton(
          key: QuizQuestionScreen.nextKey,
          label: answered
              ? QuizQuestionScreen.nextLabel
              : QuizQuestionScreen.pickToContinueLabel,
          onPressed: answered ? () => _onNext(quiz) : null,
        ),
      ),
    );
  }

  /// The hint (rating questions) and, for multi questions, how many can be
  /// picked. After a refused pick it explains why, as a live region so
  /// TalkBack reads it out.
  List<Widget> _helperLine(QuizQuestion question, TextTheme textTheme) {
    final lines = <Widget>[
      if (question.hint != null)
        Text(question.hint!, style: textTheme.bodyMedium),
      if (question.isMulti)
        Semantics(
          liveRegion: true,
          child: Text(
            _maxReached
                ? QuizQuestionScreen.maxReachedMessage(question.maxPicks)
                : question.maxPicks < question.options.length
                    ? QuizQuestionScreen.pickUpToLabel(question.maxPicks)
                    : QuizQuestionScreen.pickAnyLabel,
            style: _maxReached ? textTheme.labelMedium : textTheme.bodyMedium,
          ),
        ),
    ];
    return [
      for (final line in lines) ...[
        const SizedBox(height: AppSpacing.gapTiny),
        line,
      ],
    ];
  }
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          children: [
            Text(
              QuizQuestionScreen.loadFailedMessage,
              style: textTheme.bodyLarge,
            ),
            const SizedBox(height: AppSpacing.screenPadding),
            PrimaryButton(
              label: QuizQuestionScreen.goToStartLabel,
              onPressed: () => context.go(Routes.welcome),
            ),
          ],
        ),
      ),
    );
  }
}
