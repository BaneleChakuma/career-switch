/// Turns quiz answers into a ranked list of role matches.
///
/// Pure Dart (no Flutter imports) and a pure function: the same quiz and
/// answers always give the same result. How it works is explained in
/// docs/matching.md.
library;

import '../../quiz/domain/quiz.dart';
import '../../quiz/domain/quiz_answers.dart';

/// How the top three matches are labelled on the matches screen.
enum MatchFit {
  best('Best fit'),
  strong('Strong fit'),
  worthExploring('Worth exploring');

  const MatchFit(this.label);

  final String label;
}

/// One role and how well someone's answers fit it.
class RoleMatch {
  const RoleMatch({required this.role, required this.score, this.fit});

  final QuizRole role;

  /// 0 to 100: the points the answers earned for [role], out of the most
  /// it could possibly earn.
  final int score;

  /// Set for the top three matches only.
  final MatchFit? fit;
}

/// The most points each role can earn from the whole quiz, by role id.
///
/// A single or rating question counts the role's best option, because
/// only one option can be picked. A multi question counts the role's best
/// `max` options added together, because that is how many can be picked.
/// An option tagging several roles counts fully for each of them. A role
/// that no option tags gets 0.
Map<String, int> maxPointsByRole(Quiz quiz) {
  final most = {for (final role in quiz.roles) role.id: 0};
  for (final question in quiz.questions) {
    for (final role in quiz.roles) {
      final weights = [
        for (final option in question.options)
          if (option.weightFor(role.id) case final weight when weight > 0)
            weight,
      ]..sort((a, b) => b.compareTo(a));
      most[role.id] = most[role.id]! +
          weights.take(question.maxPicks).fold(0, (sum, w) => sum + w);
    }
  }
  return most;
}

/// Every role in [quiz], best match first, with the top three labelled.
///
/// Each role's score is divided by its own maximum, so a role that only a
/// few questions point to isn't disadvantaged against one that many do.
/// Roles with the same score keep the order they have in the content file.
List<RoleMatch> scoreMatches(Quiz quiz, QuizAnswers answers) {
  final earned = {for (final role in quiz.roles) role.id: 0};
  for (final question in quiz.questions) {
    for (final optionId in answers.selectedFor(question.id)) {
      final option = question.options.firstWhere((o) => o.id == optionId);
      for (final tag in option.tags) {
        earned[tag.role] = earned[tag.role]! + tag.weight;
      }
    }
  }

  final most = maxPointsByRole(quiz);
  double fraction(QuizRole role) {
    final possible = most[role.id]!;
    return possible == 0 ? 0 : earned[role.id]! / possible;
  }

  // Dart's sort isn't guaranteed to be stable, so ties are broken by the
  // role's position in the content file, which keeps the result the same
  // every time.
  final ranked = [...quiz.roles.indexed]..sort((a, b) {
      final byScore = fraction(b.$2).compareTo(fraction(a.$2));
      return byScore != 0 ? byScore : a.$1.compareTo(b.$1);
    });

  return [
    for (final (place, (_, role)) in ranked.indexed)
      RoleMatch(
        role: role,
        score: (fraction(role) * 100).round(),
        fit: place < MatchFit.values.length ? MatchFit.values[place] : null,
      ),
  ];
}
