/// An unfinished quiz, saved so someone can stop and carry on later (#121).
///
/// Pure Dart: turning answers into text and back is tested without
/// Flutter. Where the text is kept (on the phone for guests) is the data
/// layer's job, in `quiz_draft_store.dart`.
library;

import 'dart:convert';

import 'quiz.dart';
import 'quiz_answers.dart';

/// [answers] as JSON text, with the [quiz] content version:
///
/// ```json
/// {"version": 3, "selected": {"q01": ["q01_b"]}, "otherText": {"q18": "Nurse"}}
/// ```
String encodeQuizDraft(Quiz quiz, QuizAnswers answers) => jsonEncode({
      'version': quiz.version,
      'selected': {
        for (final question in quiz.questions)
          if (answers.isAnswered(question))
            question.id: answers.selectedFor(question.id),
      },
      'otherText': {
        for (final question in quiz.questions)
          if (answers.otherTextFor(question.id) case final text?)
            question.id: text,
      },
    });

/// The answers saved in [draft], or null if it should be thrown away.
///
/// Null when the draft was saved with another content [Quiz.version]: the
/// same option id may mean something else now, so it's safer to start
/// fresh. Also null when the text can't be read, because a broken draft
/// must never stop someone taking the quiz.
///
/// The answers are replayed through [QuizAnswers.pick], so the quiz rules
/// still apply: unknown questions and options are dropped, and a multi
/// question never gets more than its max.
QuizAnswers? decodeQuizDraft(Quiz quiz, String draft) {
  try {
    final json = jsonDecode(draft);
    if (json is! Map<String, Object?>) return null;
    if (json['version'] != quiz.version) return null;

    final selected = json['selected'];
    final otherText = json['otherText'] ?? const <String, Object?>{};
    if (selected is! Map<String, Object?>) return null;
    if (otherText is! Map<String, Object?>) return null;
    if (otherText.values.any((text) => text is! String)) return null;

    var answers = const QuizAnswers();
    for (final question in quiz.questions) {
      final picks = selected[question.id];
      if (picks == null) continue;
      if (picks is! List<Object?>) return null;
      for (final optionId in picks) {
        if (optionId is! String) return null;
        if (!question.hasOption(optionId)) continue;
        answers = answers.pick(question, optionId);
      }

      final text = otherText[question.id] as String?;
      if (text != null && question.otherOption != null) {
        answers = answers.withOtherText(question, text);
      }
    }
    return answers;
  } on FormatException {
    return null;
  }
}

/// The question number (counting from 1) to carry on from: the first one
/// not answered yet. When every question is answered, it's the last one,
/// so the person can check it and press Next to finish.
int resumeStep(Quiz quiz, QuizAnswers answers) {
  final index = quiz.questions.indexWhere((q) => !answers.isAnswered(q));
  return index == -1 ? quiz.questions.length : index + 1;
}
