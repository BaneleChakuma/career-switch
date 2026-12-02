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
  const expectedQuestions = 36;
  const expectedSections = 6;
  const expectedRoles = 10;

  /// #150: more roles come from multi-role tags, not more questions.
  const maxQuestions = 36;

  late Quiz quiz;
  setUpAll(() async => quiz = await loadQuiz(rootBundle));

  test('the bundled asset loads and validates', () {
    expect(quiz.version, greaterThanOrEqualTo(1));
    expect(quiz.questions, hasLength(expectedQuestions));
    expect(quiz.sections, hasLength(expectedSections));
    expect(quiz.roles, hasLength(expectedRoles));
    expect(quiz.questions.length, lessThanOrEqualTo(maxQuestions));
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
        (q) => q.options.any((o) => o.weightFor(role.id) > 0),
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
    expect(budget.options.where((o) => o.tags.isNotEmpty), isEmpty);
    expect(
      quiz.questions.expand((q) => q.options).map((o) => o.label),
      isNot(contains('Spending some money on a course')),
    );
  });

  // #13: the maths question leans to Data Analyst; every other role it
  // touches is a light sign (weight 1), and no answer counts against anyone.
  test('the maths question points mainly to Data Analyst', () {
    final maths = quiz.questions.singleWhere(
      (q) => q.text == 'How do you feel about working with numbers?',
    );
    final tags = [for (final o in maths.options) ...o.tags];
    expect(
      {
        for (final t in tags)
          if (t.role == 'data') t.role: t.weight,
      },
      {'data': 2},
    );
    expect(
      tags.where((t) => t.role != 'data').map((t) => t.weight),
      everyElement(1),
    );
  });

  // #150: every new core role has its own "Would you enjoy this?" question.
  test('every role has a weight-3 "I\'d enjoy it" answer', () {
    for (final role in quiz.roles) {
      expect(
        quiz.questions.expand((q) => q.options).where(
              (o) => o.label == "I'd enjoy it" && o.weightFor(role.id) == 3,
            ),
        hasLength(1),
        reason: role.name,
      );
    }
  });
}
