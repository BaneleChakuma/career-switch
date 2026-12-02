import 'package:material_ui/material_ui.dart';

import '../domain/quiz.dart';
import '../domain/quiz_answers.dart';

enum QuizLoadStatus { loading, ready, failed }

/// The quiz content plus this person's answers, for the whole app run.
///
/// It lives above the router (see [QuizScope]), not in a screen, so the
/// answers survive moving between question screens and pressing Back. It is
/// a [ChangeNotifier] so screens rebuild when an answer changes; the rules
/// themselves are in the pure-Dart [QuizAnswers].
class QuizSession extends ChangeNotifier {
  /// Starts loading the quiz from [quiz], usually `loadQuiz(rootBundle)`.
  QuizSession(Future<Quiz> quiz) {
    quiz.then(
      (loaded) {
        if (_disposed) return;
        _quiz = loaded;
        _status = QuizLoadStatus.ready;
        notifyListeners();
      },
      onError: (Object error, StackTrace stack) {
        if (_disposed) return;
        _error = error;
        _status = QuizLoadStatus.failed;
        // Broken content is a bug in our data: make it loud in debug.
        debugPrint('Quiz failed to load: $error');
        notifyListeners();
      },
    );
  }

  /// A session whose quiz is already loaded. Used by tests.
  QuizSession.ready(Quiz quiz)
      : _quiz = quiz,
        _status = QuizLoadStatus.ready;

  QuizLoadStatus _status = QuizLoadStatus.loading;
  Quiz? _quiz;
  Object? _error;
  QuizAnswers _answers = const QuizAnswers();
  bool _disposed = false;

  QuizLoadStatus get status => _status;

  /// The quiz, once [status] is [QuizLoadStatus.ready].
  Quiz? get quiz => _quiz;

  /// Why loading failed, when [status] is [QuizLoadStatus.failed].
  Object? get error => _error;

  QuizAnswers get answers => _answers;

  /// Taps [optionId] on [question]. Returns false, and changes nothing, when
  /// a multi question is already full, so the screen can say why.
  bool pick(QuizQuestion question, String optionId) {
    if (!_answers.canPick(question, optionId)) return false;
    _answers = _answers.pick(question, optionId);
    notifyListeners();
    return true;
  }

  /// Saves what was typed in [question]'s optional "Something else" box.
  /// See [QuizAnswers.withOtherText] for the rules.
  void setOtherText(QuizQuestion question, String text) {
    final next = _answers.withOtherText(question, text);
    if (identical(next, _answers)) return;
    _answers = next;
    notifyListeners();
  }

  /// Clears every answer, to start the quiz again.
  void reset() {
    _answers = const QuizAnswers();
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Makes the app's [QuizSession] available to every screen below it, and
/// rebuilds the screens that read it when it changes.
class QuizScope extends InheritedNotifier<QuizSession> {
  const QuizScope({
    super.key,
    required QuizSession session,
    required super.child,
  }) : super(notifier: session);

  static QuizSession of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<QuizScope>();
    assert(scope != null, 'No QuizScope above this widget');
    return scope!.notifier!;
  }
}
