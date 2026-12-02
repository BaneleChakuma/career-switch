import 'dart:io';

import 'package:career_switch/features/quiz/data/quiz_repository.dart';
import 'package:career_switch/features/quiz/domain/quiz.dart';
import 'package:career_switch/features/quiz/domain/quiz_parser.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Checks the real content file, so a bad edit to the questions fails CI
/// instead of crashing the quiz on a tester's phone.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Update on purpose when questions are added or removed (see
  /// docs/QUIZ_CONTENT.md).
  const expectedQuestions = 32;
  const expectedSections = 6;
  const expectedRoles = 6;

  late Quiz quiz;
  setUpAll(() async => quiz = await loadQuiz(rootBundle));

  test('the bundled asset loads and validates', () {
    expect(quiz.version, greaterThanOrEqualTo(1));
    expect(quiz.questions, hasLength(expectedQuestions));
    expect(quiz.sections, hasLength(expectedSections));
    expect(quiz.roles, hasLength(expectedRoles));
  });

  test('the file on disk is the one the app bundles', () {
    final fromDisk = parseQuiz(File(quizAssetPath).readAsStringSync());
    expect(
      fromDisk.questions.map((q) => q.id),
      quiz.questions.map((q) => q.id),
    );
  });

  test('every section has at least one question', () {
    for (final section in quiz.sections) {
      expect(
        quiz.questions.where((q) => q.sectionId == section.id),
        isNotEmpty,
        reason: section.title,
      );
    }
  });

  // #13: so no role is starved of chances to score, each one must be
  // reachable from at least this many questions.
  const minQuestionsPerRole = 6;

  test(
      'every role can be reached from at least $minQuestionsPerRole '
      'questions', () {
    for (final role in quiz.roles) {
      final reaching = quiz.questions.where(
        (q) => q.options.any((o) => o.role == role.id),
      );
      expect(
        reaching.length,
        greaterThanOrEqualTo(minQuestionsPerRole),
        reason: '${role.name} is reached from ${reaching.length} questions',
      );
    }
  });

  test('the "Something else" option is marked as other', () {
    final work = quiz.questions.singleWhere(
      (q) => q.text == 'What best describes your work right now?',
    );
    expect(work.otherOption?.label, 'Something else');
  });

  // #13: budget is asked once, on its own, and never moves a role's score.
  test('the learning budget question tags no role', () {
    final budget = quiz.questions.singleWhere(
      (q) => q.text == 'How much could you spend on learning?',
    );
    expect(budget.options.where((o) => o.role != null), isEmpty);
    expect(
      quiz.questions.expand((q) => q.options).map((o) => o.label),
      isNot(contains('Spending some money on a course')),
    );
  });

  // #13: the maths question leans to Data Analyst, lightly to QA and dev.
  test('the maths question points mainly to Data Analyst', () {
    final maths = quiz.questions.singleWhere(
      (q) => q.text == 'How do you feel about working with numbers?',
    );
    final weights = {
      for (final o in maths.options)
        if (o.role != null) o.role!: o.weight,
    };
    expect(weights, {'qa': 1, 'dev': 1, 'data': 2});
  });
}
