import 'dart:io';

import 'package:career_switch/features/matching/domain/why_you_fit.dart';
import 'package:career_switch/features/quiz/data/quiz_repository.dart';
import 'package:career_switch/features/quiz/domain/quiz.dart';
import 'package:career_switch/features/quiz/domain/quiz_answers.dart';
import 'package:career_switch/features/quiz/domain/quiz_parser.dart';
import 'package:flutter_test/flutter_test.dart';

/// A small quiz with one of each kind of question that can give a reason.
final quiz = Quiz(
  version: 1,
  roles: const [
    QuizRole(id: 'qa', name: 'QA Tester', summary: 'Checks apps.'),
    QuizRole(id: 'data', name: 'Data Analyst', summary: 'Reads numbers.'),
  ],
  sections: const [QuizSection(id: 's', title: 'S')],
  questions: [
    QuizQuestion(
      id: 'q1',
      sectionId: 's',
      type: QuestionType.single,
      text: 'What do people say about you?',
      options: const [
        QuizOption(
          id: 'q1_a',
          label: '"You notice everything"',
          tags: [RoleTag('qa', 2)],
        ),
        QuizOption(id: 'q1_b', label: 'Numbers', tags: [RoleTag('data', 2)]),
        QuizOption(id: 'q1_c', label: 'Something else', other: true),
      ],
    ),
    QuizQuestion(
      id: 'q2',
      sectionId: 's',
      type: QuestionType.rating,
      text: 'Test a new app before launch, and write down every bug.',
      hint: 'How would you feel doing this as part of your job?',
      options: const [
        QuizOption(
          id: 'q2_a',
          label: "I'd enjoy it",
          tags: [RoleTag('qa', 3), RoleTag('data', 1)],
        ),
        QuizOption(id: 'q2_b', label: 'Not sure'),
      ],
    ),
    QuizQuestion(
      id: 'q3',
      sectionId: 's',
      type: QuestionType.multi,
      text: 'Which have you done?',
      max: 3,
      options: const [
        QuizOption(id: 'q3_a', label: 'Kept records', tags: [RoleTag('qa', 2)]),
        QuizOption(
          id: 'q3_b',
          label: 'Made charts',
          tags: [RoleTag('data', 2)],
        ),
        QuizOption(id: 'q3_c', label: 'Fixed a phone'),
      ],
    ),
  ],
);

QuizAnswers answer(Quiz quiz, List<String> picks) {
  var answers = const QuizAnswers();
  for (final id in picks) {
    answers =
        answers.pick(quiz.questions.firstWhere((q) => q.hasOption(id)), id);
  }
  return answers;
}

void main() {
  test('quotes the answer, or the activity for "how would you feel"', () {
    final answers = answer(quiz, ['q1_a', 'q2_a']);
    expect(reasonsFor(quiz, answers, 'qa'), [
      // Strongest first: the weight-3 rating answer, then the weight-2 one.
      'Test a new app before launch',
      'You notice everything',
    ]);
  });

  test('at most 2, strongest first, then in question order', () {
    final answers = answer(quiz, ['q1_a', 'q3_a', 'q2_a']);
    expect(reasonsFor(quiz, answers, 'qa'), [
      'Test a new app before launch',
      'You notice everything',
    ]);
    expect(reasonsFor(quiz, answers, 'qa', limit: 3), hasLength(3));
  });

  test('a light sign (weight 1) is never given as a reason', () {
    // q2_a tags data with weight 1 only.
    expect(reasonsFor(quiz, answer(quiz, ['q2_a']), 'data'), isEmpty);
  });

  test('never quotes answers I did not give', () {
    final answers = answer(quiz, ['q1_b', 'q3_c']);
    expect(reasonsFor(quiz, answers, 'data'), ['Numbers']);
    expect(reasonsFor(quiz, answers, 'qa'), isEmpty);
    expect(reasonsFor(quiz, const QuizAnswers(), 'qa'), isEmpty);
  });

  test('with the real quiz, every reason comes from a picked answer', () {
    final real = parseQuiz(File(quizAssetPath).readAsStringSync());
    final picks = ['q03_b', 'q07_a', 'q15_b', 'q21_e', 'q24_d', 'q31_d'];
    final answers = answer(real, picks);
    final picked = [
      for (final id in picks)
        () {
          final q = real.questions.firstWhere((q) => q.hasOption(id));
          final o = q.options.firstWhere((o) => o.id == id);
          return '${q.text} ${o.label}';
        }(),
    ];
    for (final role in real.roles) {
      for (final reason in reasonsFor(real, answers, role.id)) {
        expect(
          picked.any((text) => text.contains(reason)),
          isTrue,
          reason: '${role.id}: "$reason"',
        );
      }
    }
    expect(reasonsFor(real, answers, 'data'), hasLength(2));
  });
}
