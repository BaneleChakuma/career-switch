import 'quiz.dart';

/// What someone has picked so far, by question id.
///
/// Immutable: [pick] returns a new value and leaves this one alone. That
/// makes it easy to test, and lets a screen rebuild by comparing old and
/// new answers. Pure Dart, so the rules (one pick for single and rating,
/// up to max for multi) are tested without Flutter.
class QuizAnswers {
  const QuizAnswers() : _selected = const {};

  const QuizAnswers._(this._selected);

  /// Option ids per question id, in the order they were picked.
  final Map<String, List<String>> _selected;

  /// The option ids picked for [questionId], in pick order. Unmodifiable.
  List<String> selectedFor(String questionId) =>
      _selected[questionId] ?? const [];

  bool isSelected(String questionId, String optionId) =>
      selectedFor(questionId).contains(optionId);

  bool isAnswered(QuizQuestion question) => selectedFor(question.id).isNotEmpty;

  /// How many questions have at least one pick.
  int get answeredCount => _selected.length;

  /// True when a multi question already has its maximum number of picks.
  bool isFull(QuizQuestion question) =>
      question.isMulti && selectedFor(question.id).length >= question.maxPicks;

  /// Whether tapping [optionId] would change anything. False only for an
  /// unpicked option on a full multi question, which is when the screen
  /// says "Pick up to N".
  bool canPick(QuizQuestion question, String optionId) =>
      !isFull(question) || isSelected(question.id, optionId);

  /// The answers after tapping [optionId] on [question].
  ///
  /// Single and rating: it becomes the only pick. Multi: it is toggled, but
  /// a new pick is ignored once [isFull] (check [canPick] first to tell the
  /// person why).
  QuizAnswers pick(QuizQuestion question, String optionId) {
    if (!question.hasOption(optionId)) {
      throw ArgumentError.value(
        optionId,
        'optionId',
        'Not an option of ${question.id}',
      );
    }

    final List<String> next;
    if (!question.isMulti) {
      next = [optionId];
    } else if (isSelected(question.id, optionId)) {
      next = [...selectedFor(question.id)]..remove(optionId);
    } else if (isFull(question)) {
      return this;
    } else {
      next = [...selectedFor(question.id), optionId];
    }

    final selected = {..._selected};
    if (next.isEmpty) {
      selected.remove(question.id);
    } else {
      selected[question.id] = List.unmodifiable(next);
    }
    return QuizAnswers._(Map.unmodifiable(selected));
  }
}
