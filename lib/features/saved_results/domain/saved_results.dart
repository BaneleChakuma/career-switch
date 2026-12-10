/// What an account keeps (#23): the finished quiz, the matches it gave
/// and the chosen role.
///
/// Pure Dart, so reading and writing the database row is tested without
/// Flutter or a network.
library;

import 'dart:convert';

import '../../privacy/domain/consent.dart';

class SavedResults {
  const SavedResults({
    this.answers,
    this.topRoles = const [],
    this.chosenRole,
    this.consent,
  });

  /// Reads a `user_results` row. A column that isn't what we expect counts
  /// as empty, so one bad value never loses the rest.
  factory SavedResults.fromRow(Map<String, Object?> row) {
    final answers = row['answers'];
    final topRoles = row['top_roles'];
    final chosenRole = row['chosen_role'];
    return SavedResults(
      answers: answers is Map<String, Object?> ? jsonEncode(answers) : null,
      topRoles: topRoles is List<Object?>
          ? topRoles.whereType<String>().toList()
          : const [],
      chosenRole: chosenRole is String ? chosenRole : null,
      consent: ConsentDecision.fromJson(row['consent']),
    );
  }

  /// The finished quiz as `encodeQuizDraft` writes it, or null.
  final String? answers;

  /// Role ids of the best matches, best first.
  final List<String> topRoles;

  final String? chosenRole;

  /// The yes to "Save your results?" that allows this to be stored.
  final ConsentDecision? consent;

  Map<String, Object?> toRow() {
    final answers = this.answers;
    return {
      'answers': answers == null ? null : jsonDecode(answers),
      'top_roles': topRoles,
      'chosen_role': chosenRole,
      'consent': consent?.toJson(),
    };
  }

  @override
  bool operator ==(Object other) =>
      other is SavedResults &&
      other.answers == answers &&
      // Role ids never contain spaces.
      other.topRoles.join(' ') == topRoles.join(' ') &&
      other.chosenRole == chosenRole &&
      other.consent == consent;

  @override
  int get hashCode =>
      Object.hash(answers, topRoles.join(' '), chosenRole, consent);
}
