/// Everything the Top matches screen shows, worked out in pure Dart so the
/// screen only lays it out.
library;

import '../../quiz/domain/quiz.dart';
import '../../quiz/domain/quiz_answers.dart';
import '../../roles/domain/role_catalogue.dart';
import 'also_worth_a_look.dart';
import 'match_scorer.dart';
import 'why_you_fit.dart';

class MatchResults {
  MatchResults({
    required List<RoleMatch> top,
    required List<RoleMatch> others,
    required List<CatalogueRole> alsoWorthALook,
    required Map<String, List<String>> reasons,
  })  : _reasons = Map.unmodifiable(reasons),
        top = List.unmodifiable(top),
        others = List.unmodifiable(others),
        alsoWorthALook = List.unmodifiable(alsoWorthALook);

  /// The best matches, each with its fit label: 3, or fewer if the quiz
  /// has fewer roles.
  final List<RoleMatch> top;

  /// Every other core role, best first, for "See all roles".
  final List<RoleMatch> others;

  /// Up to 3 explore roles related to [top] (#151).
  final List<CatalogueRole> alsoWorthALook;

  final Map<String, List<String>> _reasons;

  /// Up to 2 of the person's own answers that pointed to a [top] role
  /// (#17). Empty when none clearly did.
  List<String> reasonsFor(String roleId) => _reasons[roleId] ?? const [];
}

MatchResults buildMatchResults({
  required Quiz quiz,
  required QuizAnswers answers,
  required RoleCatalogue catalogue,
}) {
  final ranked = scoreMatches(quiz, answers);
  final top = [
    for (final match in ranked)
      if (match.fit != null) match,
  ];
  return MatchResults(
    top: top,
    others: ranked.skip(top.length).toList(),
    alsoWorthALook: alsoWorthALook(
      catalogue,
      [for (final match in top) match.role.id],
    ),
    reasons: {
      for (final match in top)
        match.role.id: reasonsFor(quiz, answers, match.role.id),
    },
  );
}
