/// "Because you chose: …" (#17): the answers that pointed to a role,
/// quoted back to the person so the match doesn't feel random.
library;

import '../../quiz/domain/quiz.dart';
import '../../quiz/domain/quiz_answers.dart';

/// Only clear signs count as reasons. A weight-1 tag is a light sign (see
/// docs/matching.md): fine for nudging a score, too weak to quote as why.
const int minReasonWeight = 2;

/// Up to [limit] of the person's own answers that pointed to [roleId],
/// strongest first, then in question order. Empty when none did.
///
/// A "How would you feel doing this?" question quotes the activity (its
/// text up to the first comma or full stop), because "I'd enjoy it" means
/// nothing on its own. Other questions quote the answer. Answers that
/// weren't picked, and the free "Something else" text, are never quoted.
List<String> reasonsFor(
  Quiz quiz,
  QuizAnswers answers,
  String roleId, {
  int limit = 2,
}) {
  final found = <({int weight, int order, String text})>[];
  for (final (order, question) in quiz.questions.indexed) {
    for (final option in question.options) {
      if (!answers.isSelected(question.id, option.id)) continue;
      final weight = option.weightFor(roleId);
      if (weight < minReasonWeight) continue;
      found.add((weight: weight, order: order, text: _quote(question, option)));
    }
  }
  found.sort(
    (a, b) => a.weight != b.weight
        ? b.weight.compareTo(a.weight)
        : a.order.compareTo(b.order),
  );
  return [for (final f in found.take(limit)) f.text];
}

String _quote(QuizQuestion question, QuizOption option) {
  final text = question.type == QuestionType.rating
      ? question.text.split(RegExp('[.,]')).first
      : option.label;
  // The quote marks are added when shown, so drop any in the wording.
  return text.replaceAll('"', '').trim();
}
