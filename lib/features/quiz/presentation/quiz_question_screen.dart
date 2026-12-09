import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../observability/analytics.dart';
import '../../../observability/analytics_event.dart';
import '../../../router/routes.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/answer_option.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/progress_bar.dart';
import '../../../widgets/motion/deliberate_beat.dart';
import '../../../widgets/stepping_stones_loader.dart';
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
  const QuizQuestionScreen({
    super.key,
    required this.step,
    this.resumed = false,
  });

  /// Question number, counting from 1.
  final int step;

  /// Opened by "Continue the quiz" (or by Back from such a question), so
  /// the screen below is Welcome, not the previous question (#121).
  final bool resumed;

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

  /// The optional box under "Something else" (#120). Wording from the
  /// prototype. It's the same box for any question with that option.
  static const Key otherTextKey = Key('quiz-other-text');
  static const String otherTextLabel = 'What do you do? (optional)';
  static const String otherTextHint = 'e.g. Nurse, taxi driver, chef';
  static const String otherTextHelper =
      'We use this to spot skills you can bring into tech.';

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

  void _onNext(QuizSession session, Quiz quiz) {
    final total = quiz.questions.length;
    final isLast = widget.step == total;
    // Which question was answered, never the answer (#19, #129).
    final analytics = AnalyticsScope.of(context)
      ..capture(
        AnalyticsEvent.questionAnswered(
          questionId: quiz.questions[widget.step - 1].id,
          step: widget.step,
          total: total,
        ),
      );
    if (isLast) {
      analytics.capture(
        AnalyticsEvent.quizCompleted(
          answered: session.answers.answeredCount,
          total: total,
        ),
      );
    }
    // The quiz is done: the saved draft is cleared (#121).
    if (isLast) session.finish();
    // After the last question comes the region step (not a question),
    // then the matches.
    context.push(isLast ? Routes.region : Routes.quiz(widget.step + 1));
  }

  @override
  Widget build(BuildContext context) {
    final session = QuizScope.of(context);
    final ready = session.status != QuizLoadStatus.loading;

    // Starting the quiz afresh opens on the stepping stones, on purpose:
    // the quiz loads from the app's own files far too fast for a loader to
    // ever show otherwise. Later questions, and "Continue the quiz", only
    // show it if loading really is slow.
    if (widget.step == 1 && !widget.resumed) {
      return DeliberateBeat(
        minimum: AppDurations.quizStartBeat,
        ready: ready,
        loader: (context, _) => const _Loading(delay: Duration.zero),
        builder: (context) => _buildLoaded(context, session),
      );
    }
    if (!ready) return const _Loading();
    return _buildLoaded(context, session);
  }

  Widget _buildLoaded(BuildContext context, QuizSession session) {
    switch (session.status) {
      case QuizLoadStatus.loading:
        return const _Loading();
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

    // After "Continue the quiz" the stack is Welcome, then this question.
    // Back (system or app bar) swaps this screen for the previous question,
    // also marked resumed, so it works as if the quiz was never closed.
    // Only Back on question 1 returns to Welcome.
    final backToPrevious = widget.resumed && widget.step > 1;

    return PopScope(
      canPop: !backToPrevious,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        context.pushReplacement(Routes.quizResumed(widget.step - 1));
      },
      child: Scaffold(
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
              if (_otherPicked(question, session))
                _OtherTextField(
                  initialText: answers.otherTextFor(question.id) ?? '',
                  onChanged: (text) => session.setOtherText(question, text),
                ),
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
            onPressed: answered ? () => _onNext(session, quiz) : null,
          ),
        ),
      ),
    );
  }

  bool _otherPicked(QuizQuestion question, QuizSession session) {
    final other = question.otherOption;
    return other != null && session.answers.isSelected(question.id, other.id);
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

/// The optional "What do you do?" box shown when "Something else" is
/// picked. Empty is fine: Next works either way. What's typed is saved
/// with the answers and never shown to anyone else.
class _OtherTextField extends StatefulWidget {
  const _OtherTextField({required this.initialText, required this.onChanged});

  final String initialText;
  final ValueChanged<String> onChanged;

  @override
  State<_OtherTextField> createState() => _OtherTextFieldState();
}

class _OtherTextFieldState extends State<_OtherTextField> {
  // Owned here, not rebuilt from the answers each time, so the cursor
  // doesn't jump while typing. The saved text seeds it when the box
  // reappears, such as after pressing Back.
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialText);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.gapTiny),
        // The field carries this label for TalkBack, so the visible copy
        // is hidden from it to avoid reading it twice.
        ExcludeSemantics(
          child: Text(
            QuizQuestionScreen.otherTextLabel,
            style: textTheme.labelLarge,
          ),
        ),
        const SizedBox(height: AppSpacing.gapHairline),
        Semantics(
          label: QuizQuestionScreen.otherTextLabel,
          child: TextField(
            key: QuizQuestionScreen.otherTextKey,
            controller: _controller,
            onChanged: widget.onChanged,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            style: textTheme.bodyLarge,
            decoration: InputDecoration(
              hintText: QuizQuestionScreen.otherTextHint,
              // Part of the field, so TalkBack reads it with the label.
              helperText: QuizQuestionScreen.otherTextHelper,
              helperStyle: textTheme.bodySmall,
              // Wraps instead of being cut off at large text sizes.
              helperMaxLines: 4,
            ),
          ),
        ),
      ],
    );
  }
}

/// The stepping stones, full screen, while the quiz loads.
class _Loading extends StatelessWidget {
  const _Loading({this.delay = SteppingStonesLoader.defaultDelay});

  final Duration delay;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SteppingStonesLoader(
          label: QuizQuestionScreen.loadingLabel,
          delay: delay,
        ),
      ),
    );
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
