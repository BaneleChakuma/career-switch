import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/quiz_draft_store.dart';
import '../domain/quiz.dart';
import '../domain/quiz_answers.dart';
import '../domain/quiz_draft.dart' as draft;

enum QuizLoadStatus { loading, ready, failed }

/// The quiz content plus this person's answers, for the whole app run.
///
/// It lives above the router (see [QuizScope]), not in a screen, so the
/// answers survive moving between question screens and pressing Back. It is
/// a [ChangeNotifier] so screens rebuild when an answer changes; the rules
/// themselves are in the pure-Dart [QuizAnswers].
///
/// Every change is also saved to a [QuizDraftStore] (on the phone), so an
/// unfinished quiz can be continued after the app is closed (#121).
class QuizSession extends ChangeNotifier {
  /// Starts loading the quiz from [quiz], usually `loadQuiz(rootBundle)`,
  /// then restores any unfinished quiz saved in [store]. Without a store,
  /// nothing outlives the app run.
  QuizSession(Future<Quiz> quiz, {QuizDraftStore? store})
      : _store = store ?? InMemoryQuizDraftStore() {
    _load(quiz);
  }

  /// A session whose quiz is already loaded. Used by tests.
  QuizSession.ready(Quiz quiz, {QuizDraftStore? store})
      : _quiz = quiz,
        _store = store ?? InMemoryQuizDraftStore(),
        _status = QuizLoadStatus.ready;

  final QuizDraftStore _store;
  QuizLoadStatus _status = QuizLoadStatus.loading;
  Quiz? _quiz;
  Object? _error;
  QuizAnswers _answers = const QuizAnswers();
  bool _finished = false;

  /// The last finished quiz, kept while a retake is under way (#119).
  QuizAnswers? _previous;
  bool _disposed = false;

  Future<void> _load(Future<Quiz> quiz) async {
    final Quiz loaded;
    try {
      loaded = await quiz;
    } catch (error) {
      if (_disposed) return;
      _error = error;
      _status = QuizLoadStatus.failed;
      // Broken content is a bug in our data: make it loud in debug.
      debugPrint('Quiz failed to load: $error');
      notifyListeners();
      return;
    }
    _quiz = loaded;
    _answers = await _restore(loaded) ?? const QuizAnswers();
    if (_disposed) return;
    _status = QuizLoadStatus.ready;
    notifyListeners();
  }

  /// The saved unfinished quiz, or null. A draft that doesn't fit this
  /// content (an older version, or unreadable) is deleted, so it's not
  /// tried again on every start.
  Future<QuizAnswers?> _restore(Quiz quiz) async {
    try {
      final saved = await _store.read();
      if (saved == null) return null;
      final answers = draft.decodeQuizDraft(quiz, saved);
      if (answers == null) await _store.clear();
      return answers;
    } catch (error) {
      // Storage trouble must never stop someone taking the quiz.
      debugPrint('Saved quiz could not be read: $error');
      return null;
    }
  }

  /// Saves the answers in the background. A failure only means they won't
  /// survive closing the app, so it's logged, not shown.
  void _save() {
    final quiz = _quiz;
    if (quiz == null) return;
    unawaited(
      _store.write(draft.encodeQuizDraft(quiz, _answers)).catchError(
            (Object error) => debugPrint('Quiz could not be saved: $error'),
          ),
    );
  }

  void _clearSaved() {
    unawaited(
      _store.clear().catchError(
            (Object error) =>
                debugPrint('Saved quiz could not be cleared: $error'),
          ),
    );
  }

  QuizLoadStatus get status => _status;

  /// The quiz, once [status] is [QuizLoadStatus.ready].
  Quiz? get quiz => _quiz;

  /// Why loading failed, when [status] is [QuizLoadStatus.failed].
  Object? get error => _error;

  /// The answers being given now, on the question screens.
  QuizAnswers get answers => _answers;

  /// The answers Top matches is built from: the last finished quiz while a
  /// retake is under way, otherwise the current answers.
  QuizAnswers get resultAnswers => _previous ?? _answers;

  /// The last finished quiz, or null if none was finished since the app
  /// opened. This is what an account saves (#23).
  QuizAnswers? get finishedAnswers => _finished ? _answers : _previous;

  /// True between [retake] and finishing the new quiz.
  bool get isRetaking => _previous != null;

  /// True when some questions are answered but the quiz isn't finished,
  /// so Welcome offers "Continue the quiz".
  bool get hasUnfinishedQuiz => !_finished && _answers.answeredCount > 0;

  /// The question number to continue from (see [draft.resumeStep]). Only
  /// meaningful once the quiz is loaded.
  int get resumeStep => draft.resumeStep(_quiz!, _answers);

  /// Taps [optionId] on [question]. Returns false, and changes nothing, when
  /// a multi question is already full, so the screen can say why.
  bool pick(QuizQuestion question, String optionId) {
    if (!_answers.canPick(question, optionId)) return false;
    _answers = _answers.pick(question, optionId);
    // A change after finishing (Back from the next step) makes the quiz
    // unfinished again, until Next on the last question.
    _finished = false;
    _save();
    notifyListeners();
    return true;
  }

  /// Saves what was typed in [question]'s optional "Something else" box.
  /// See [QuizAnswers.withOtherText] for the rules.
  void setOtherText(QuizQuestion question, String text) {
    final next = _answers.withOtherText(question, text);
    if (identical(next, _answers)) return;
    _answers = next;
    _save();
    notifyListeners();
  }

  /// The last question's Next was pressed. The saved draft is cleared, but
  /// the answers stay for the matches.
  void finish() {
    _finished = true;
    _previous = null;
    _clearSaved();
    notifyListeners();
  }

  /// Brings back a finished quiz saved with the account (#23). A quiz
  /// finished on this phone stays. One that's under way stays too, and
  /// [answers] become the results until it's finished, as in a [retake].
  void restoreFinished(QuizAnswers answers) {
    if (finishedAnswers != null) return;
    if (_answers.answeredCount > 0) {
      _previous = answers;
    } else {
      _answers = answers;
      _finished = true;
    }
    notifyListeners();
  }

  /// Clears every answer, the saved draft and any old results, to start
  /// again from nothing (Start again on Welcome, and log out).
  void reset() {
    _answers = const QuizAnswers();
    _finished = false;
    _previous = null;
    _clearSaved();
    notifyListeners();
  }

  /// "Retake the quiz" on Profile (#119): a fresh quiz, while the last
  /// finished one stays in [resultAnswers] until the new one is finished.
  /// With no finished quiz, it's the same as [reset].
  void retake() {
    final previous = _finished ? _answers : _previous;
    reset();
    _previous = previous;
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

  /// The session, or null when a screen is shown on its own without one
  /// (as some widget tests do).
  static QuizSession? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<QuizScope>()?.notifier;
}
