import 'dart:io';

import 'package:career_switch/features/matching/domain/match_results.dart';
import 'package:career_switch/features/matching/domain/match_scorer.dart';
import 'package:career_switch/features/quiz/data/quiz_repository.dart';
import 'package:career_switch/features/quiz/domain/quiz.dart';
import 'package:career_switch/features/quiz/domain/quiz_answers.dart';
import 'package:career_switch/features/quiz/domain/quiz_parser.dart';
import 'package:career_switch/features/roles/domain/role_catalogue.dart';
import 'package:career_switch/features/pay/data/pay_repository.dart';
import 'package:flutter_test/flutter_test.dart';

/// Uses the real quiz and role catalogue, read from disk.
void main() {
  final quiz = parseQuiz(File(quizAssetPath).readAsStringSync());
  final catalogue =
      parseRoleCatalogue(File(roleSalariesAssetPath).readAsStringSync());

  QuizAnswers answer(List<String> picks) {
    var answers = const QuizAnswers();
    for (final id in picks) {
      final QuizQuestion q = quiz.questions.firstWhere((q) => q.hasOption(id));
      answers = answers.pick(q, id);
    }
    return answers;
  }

  test('top 3 are the best matches, labelled; the rest follow in order', () {
    // Someone who'd enjoy coding and putting apps online.
    final results = buildMatchResults(
      quiz: quiz,
      catalogue: catalogue,
      answers: answer(['q10_a', 'q35_a', 'q19_e', 'q20_d', 'q03_e']),
    );

    expect(results.top, hasLength(3));
    expect(results.top.map((m) => m.fit), [
      MatchFit.best,
      MatchFit.strong,
      MatchFit.worthExploring,
    ]);
    expect(results.top.first.role.id, 'devops');
    expect(results.others, hasLength(quiz.roles.length - 3));
    expect(results.others.map((m) => m.fit), everyElement(isNull));

    final all = [...results.top, ...results.others];
    expect(
      all.map((m) => m.role.id).toSet(),
      quiz.roles.map((r) => r.id).toSet(),
    );
  });

  test('also worth a look comes from the top 3', () {
    final results = buildMatchResults(
      quiz: quiz,
      catalogue: catalogue,
      answers: answer(['q09_a', 'q03_d', 'q17_d', 'q15_d']),
    );
    expect(results.top.first.role.id, 'ux');
    expect(results.alsoWorthALook, isNotEmpty);
    expect(results.alsoWorthALook.length, lessThanOrEqualTo(3));
    final top = results.top.map((m) => m.role.id).toSet();
    for (final role in results.alsoWorthALook) {
      expect(role.tier, RoleTier.explore);
      expect(role.relatedCore.any(top.contains), isTrue, reason: role.id);
    }
  });

  test('a quiz with fewer than 3 roles gives fewer top matches', () {
    final small = Quiz(
      version: 1,
      roles: [quiz.roles.first],
      sections: quiz.sections,
      questions: const [],
    );
    final results = buildMatchResults(
      quiz: small,
      catalogue: catalogue,
      answers: const QuizAnswers(),
    );
    expect(results.top, hasLength(1));
    expect(results.others, isEmpty);
  });
}
