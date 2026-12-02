import 'dart:io';

import 'package:career_switch/features/matching/domain/match_scorer.dart';
import 'package:career_switch/features/quiz/data/quiz_repository.dart';
import 'package:career_switch/features/quiz/domain/quiz.dart';
import 'package:career_switch/features/quiz/domain/quiz_answers.dart';
import 'package:career_switch/features/quiz/domain/quiz_parser.dart';
import 'package:flutter_test/flutter_test.dart';

/// Realistic people answering every real question. Each answers like a
/// real person would: mostly in one direction, with a few answers that
/// point elsewhere, and "not sure" where it fits. If a wording or weight
/// change in assets/quiz/questions.json moves someone out of their top 3,
/// these fail, so the change is made on purpose.
class _Persona {
  const _Persona(this.name, this.expectedTop3, this.picks);

  final String name;

  /// A role that must be in this person's top 3.
  final String expectedTop3;

  /// Option ids, in the order they'd be picked.
  final List<String> picks;
}

const _personas = [
  _Persona('Thandi, admin and office work', 'qa', [
    'q01_b', 'q02_a', 'q03_b', 'q04_b', 'q05_a', //
    'q06_a', 'q07_b', 'q08_b', 'q09_c', 'q10_c', 'q11_b', 'q12_a',
    'q33_b', 'q34_b', 'q35_c', 'q36_b',
    'q13_a', 'q14_a', 'q15_a', 'q16_a', 'q17_a',
    'q18_b', 'q19_b', 'q19_a', 'q20_a', 'q21_c', 'q31_b',
    'q22_a', 'q23_a', 'q24_c', 'q25_a',
    'q26_b', 'q27_e', 'q28_a', 'q29_b', 'q32_a', 'q30_b',
  ]),
  _Persona('Sipho, retail and customer service', 'support', [
    'q01_a', 'q02_a', 'q03_c', 'q04_a', 'q05_c', //
    'q06_b', 'q07_c', 'q08_a', 'q09_b', 'q10_c', 'q11_b', 'q12_c',
    'q33_b', 'q34_c', 'q35_c', 'q36_c',
    'q13_c', 'q14_c', 'q15_a', 'q16_e', 'q17_b',
    'q18_a', 'q19_a', 'q19_d', 'q20_a', 'q21_b', 'q31_a',
    'q22_d', 'q23_c', 'q24_b', 'q25_a',
    'q26_b', 'q27_a', 'q28_a', 'q29_b', 'q29_d', 'q32_a', 'q30_a',
  ]),
  _Persona('Lerato, student who has built small things', 'dev', [
    'q01_d', 'q02_a', 'q03_e', 'q04_e', 'q05_e', //
    'q06_b', 'q07_b', 'q08_c', 'q09_b', 'q10_a', 'q11_b', 'q12_a',
    'q33_c', 'q34_c', 'q35_b', 'q36_c',
    'q13_d', 'q14_b', 'q15_a', 'q16_d', 'q17_e',
    'q18_d', 'q19_e', 'q19_c', 'q20_c', 'q21_c', 'q31_c',
    'q22_c', 'q23_b', 'q24_a', 'q25_b',
    'q26_d', 'q27_c', 'q28_c', 'q29_a', 'q29_b', 'q32_b', 'q30_c',
  ]),
  _Persona('Ayanda, bookkeeper who lives in spreadsheets', 'data', [
    'q01_b', 'q02_a', 'q03_b', 'q04_b', 'q05_b', //
    'q06_b', 'q07_a', 'q08_c', 'q09_c', 'q10_b', 'q11_b', 'q12_a',
    'q33_c', 'q34_b', 'q35_c', 'q36_b',
    'q13_b', 'q14_a', 'q15_b', 'q16_b', 'q17_c',
    'q18_b', 'q19_b', 'q19_e', 'q20_a', 'q21_e', 'q31_d',
    'q22_f', 'q23_a', 'q24_c', 'q25_b',
    'q26_c', 'q27_d', 'q28_b', 'q29_a', 'q29_b', 'q32_c', 'q30_c',
  ]),
  _Persona('Nomsa, runs social media for a small shop', 'ux', [
    'q01_c', 'q02_a', 'q03_d', 'q04_e', 'q05_d', //
    'q06_c', 'q07_b', 'q08_b', 'q09_a', 'q10_b', 'q11_c', 'q12_c',
    'q33_c', 'q34_b', 'q35_c', 'q36_c',
    'q13_a', 'q14_d', 'q15_d', 'q16_e', 'q17_d',
    'q18_a', 'q19_c', 'q19_a', 'q20_b', 'q21_b', 'q31_a',
    'q22_b', 'q23_d', 'q24_a', 'q25_d',
    'q26_b', 'q27_e', 'q28_a', 'q29_b', 'q32_b', 'q30_d',
  ]),
  _Persona('Kagiso, bank fraud desk', 'cyber', [
    'q01_c', 'q02_a', 'q03_a', 'q04_b', 'q05_f', //
    'q06_b', 'q07_b', 'q08_c', 'q09_c', 'q10_b', 'q11_a', 'q12_a',
    'q33_b', 'q34_c', 'q35_b', 'q36_b',
    'q13_e', 'q14_a', 'q15_a', 'q16_c', 'q17_f',
    'q18_b', 'q19_f', 'q19_b', 'q20_b', 'q21_c', 'q31_c',
    'q22_a', 'q23_b', 'q24_b', 'q25_d',
    'q26_c', 'q27_c', 'q28_b', 'q29_a', 'q32_b', 'q30_c',
  ]),
  _Persona('Bongani, the "IT person" at a logistics office', 'sysadmin', [
    'q01_c', 'q02_a', 'q03_c', 'q04_a', 'q05_g', //
    'q06_b', 'q07_b', 'q08_b', 'q09_c', 'q10_b', 'q11_b', 'q12_a',
    'q33_a', 'q34_c', 'q35_b', 'q36_c',
    'q13_d', 'q14_b', 'q15_c', 'q16_d', 'q17_e',
    'q18_b', 'q19_d', 'q19_e', 'q20_b', 'q21_c', 'q31_b',
    'q22_b', 'q23_a', 'q24_b', 'q25_a',
    'q26_c', 'q27_d', 'q28_b', 'q29_a', 'q29_b', 'q32_b', 'q30_b',
  ]),
  _Persona('Zanele, project clerk at a municipality', 'ba', [
    'q01_b', 'q02_a', 'q03_b', 'q04_b', 'q05_b', //
    'q06_b', 'q07_a', 'q08_c', 'q09_a', 'q10_c', 'q11_c', 'q12_c',
    'q33_c', 'q34_a', 'q35_c', 'q36_b',
    'q13_c', 'q14_a', 'q15_c', 'q16_e', 'q17_b',
    'q18_b', 'q19_a', 'q19_b', 'q20_a', 'q21_d', 'q31_b',
    'q22_a', 'q23_c', 'q24_c', 'q25_d',
    'q26_b', 'q27_d', 'q28_b', 'q29_b', 'q29_c', 'q32_b', 'q30_c',
  ]),
  _Persona('Thabo, mechanic who automates things at home', 'devops', [
    'q01_d', 'q02_a', 'q03_e', 'q04_e', 'q05_g', //
    'q06_b', 'q07_b', 'q08_c', 'q09_c', 'q10_a', 'q11_b', 'q12_a',
    'q33_b', 'q34_c', 'q35_a', 'q36_c',
    'q13_d', 'q14_b', 'q15_a', 'q16_d', 'q17_e',
    'q18_c', 'q19_e', 'q19_d', 'q20_c', 'q21_b', 'q31_c',
    'q22_b', 'q23_b', 'q24_a', 'q25_b',
    'q26_c', 'q27_c', 'q28_b', 'q29_a', 'q29_b', 'q29_c', 'q32_b', 'q30_c',
  ]),
  _Persona('Precious, call-centre quality checker who speaks 3 languages',
      'ai_trainer', [
    'q01_b', 'q02_a', 'q03_a', 'q04_b', 'q05_a', //
    'q06_a', 'q07_b', 'q08_b', 'q09_b', 'q10_c', 'q11_b', 'q12_a',
    'q33_c', 'q34_b', 'q35_c', 'q36_a',
    'q13_a', 'q14_a', 'q15_a', 'q16_a', 'q17_a',
    'q18_a', 'q19_b', 'q19_a', 'q20_a', 'q21_b', 'q31_a',
    'q22_a', 'q23_a', 'q24_a', 'q25_a',
    'q26_b', 'q27_a', 'q28_a', 'q29_b', 'q29_d', 'q32_a', 'q30_a',
  ]),
];

void main() {
  // Read straight from disk: this test is pure Dart and needs no
  // Flutter asset bundle.
  final quiz = parseQuiz(File(quizAssetPath).readAsStringSync());

  QuizAnswers answer(List<String> picks) {
    var answers = const QuizAnswers();
    for (final optionId in picks) {
      final QuizQuestion question = quiz.questions.firstWhere(
        (q) => q.hasOption(optionId),
        orElse: () => throw StateError('No option $optionId in the quiz'),
      );
      answers = answers.pick(question, optionId);
    }
    return answers;
  }

  for (final persona in _personas) {
    test('${persona.name}: ${persona.expectedTop3} is in the top 3', () {
      final answers = answer(persona.picks);
      expect(
        answers.answeredCount,
        quiz.questions.length,
        reason: 'the persona answers every question',
      );

      final matches = scoreMatches(quiz, answers);
      final top3 = [for (final m in matches.take(3)) m.role.id];
      expect(
        top3,
        contains(persona.expectedTop3),
        reason: [for (final m in matches) '${m.role.id} ${m.score}'].join(
          ', ',
        ),
      );
    });
  }

  test('every role is in the top 3 for at least one persona', () {
    final reached = {
      for (final persona in _personas)
        ...scoreMatches(quiz, answer(persona.picks)).take(3).map(
              (m) => m.role.id,
            ),
    };
    expect(reached, containsAll(quiz.roles.map((r) => r.id)));
  });
}
