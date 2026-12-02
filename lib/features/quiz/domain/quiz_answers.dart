import 'quiz.dart';

/// What someone has picked so far, by question id.
///
/// Immutable: [pick] returns a new value and leaves this one alone. That
/// makes it easy to test, and lets a screen rebuild by comparing old and
/// new answers. Pure Dart, so the rules (one pick for single and rating,
/// up to max for multi) are tested without Flutter.
class QuizAnswers {
  const QuizAnswers()
      : _selected = const {},
        _otherText = const {};

  const QuizAnswers._(this._selected, this._otherText);

  /// Option ids per question id, in the order they were picked.
  final Map<String, List<String>> _selected;

  /// What someone typed under "Something else", by question id (#120).
  /// Only kept while that question's "Something else" option is picked.
  final Map<String, String> _otherText;

  /// The text typed under "Something else" for [questionId], or null if
  /// nothing was typed. It's private to this person: it helps spot skills
  /// they already have and is never shown to anyone else.
  String? otherTextFor(String questionId) => _otherText[questionId];

  /// The answers with [text] saved for [question]'s "Something else" box.
  ///
  /// The text is trimmed, and blank text removes it, because the box is
  /// optional. It's ignored unless "Something else" is picked, so a stale
  /// answer can't be saved for an option the person no longer has.
  QuizAnswers withOtherText(QuizQuestion question, String text) {
    final other = question.otherOption;
    if (other == null) {
      throw ArgumentError.value(
        question.id,
        'question',
        'Has no "Something else" option',
      );
    }
    if (!isSelected(question.id, other.id)) return this;

    final trimmed = text.trim();
    final otherText = {..._otherText};
    if (trimmed.isEmpty) {
      otherText.remove(question.id);
    } else {
      otherText[question.id] = trimmed;
    }
    return QuizAnswers._(_selected, Map.unmodifiable(otherText));
  }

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

    // Unpicking "Something else" drops what was typed under it.
    final other = question.otherOption;
    var otherText = _otherText;
    if (other != null &&
        !next.contains(other.id) &&
        _otherText.containsKey(question.id)) {
      otherText = Map.unmodifiable({..._otherText}..remove(question.id));
    }
    return QuizAnswers._(Map.unmodifiable(selected), otherText);
  }
}
