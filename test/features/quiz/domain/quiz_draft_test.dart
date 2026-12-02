import 'dart:convert';

import 'package:career_switch/features/quiz/domain/quiz_answers.dart';
import 'package:career_switch/features/quiz/domain/quiz_draft.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/test_quiz.dart';

/// #121: an unfinished quiz is saved on the phone and restored later.
void main() {
  final quiz = buildTestQuiz();
  final q1 = quiz.questions[0];
  final q2 = quiz.questions[1];
  final q3 = quiz.questions[2];

  QuizAnswers roundTrip(QuizAnswers answers) =>
      decodeQuizDraft(quiz, encodeQuizDraft(quiz, answers))!;

  group('save and restore', () {
    test('restores single, rating and multi picks in order', () {
      final answers = const QuizAnswers()
          .pick(q1, 'q1_b')
          .pick(q2, 'q2_a')
          .pick(q3, 'q3_c')
          .pick(q3, 'q3_a');

      final restored = roundTrip(answers);
      expect(restored.selectedFor('q1'), ['q1_b']);
      expect(restored.selectedFor('q2'), ['q2_a']);
      expect(restored.selectedFor('q3'), ['q3_c', 'q3_a']);
      expect(restored.answeredCount, 3);
    });

    test('restores the "Something else" text', () {
      final answers =
          const QuizAnswers().pick(q1, 'q1_c').withOtherText(q1, 'Nurse');
      expect(roundTrip(answers).otherTextFor('q1'), 'Nurse');
    });

    test('an empty draft restores as no answers', () {
      expect(roundTrip(const QuizAnswers()).answeredCount, 0);
    });

    test('saves the content version with the answers', () {
      final saved = jsonDecode(encodeQuizDraft(quiz, const QuizAnswers()));
      expect((saved as Map)['version'], quiz.version);
    });
  });

  group('a draft that no longer fits starts fresh', () {
    test('a draft from another content version is ignored', () {
      final draft = jsonEncode({
        'version': quiz.version - 1,
        'selected': {
          'q1': ['q1_a'],
        },
      });
      expect(decodeQuizDraft(quiz, draft), isNull);
    });

    for (final broken in [
      '',
      'not json',
      '[]',
      '{"version": "1"}',
      '{"version": 1, "selected": []}',
      '{"version": 1, "selected": {"q1": "q1_a"}}',
      '{"version": 1, "selected": {"q1": [1]}}',
      '{"version": 1, "selected": {}, "otherText": {"q1": 2}}',
    ]) {
      test('unreadable data is ignored: $broken', () {
        expect(decodeQuizDraft(quiz, broken), isNull);
      });
    }

    test('unknown questions and options are dropped, the rest is kept', () {
      final draft = jsonEncode({
        'version': quiz.version,
        'selected': {
          'q1': ['q1_gone'],
          'q2': ['q2_b'],
          'q99': ['q99_a'],
        },
      });
      final restored = decodeQuizDraft(quiz, draft)!;
      expect(restored.isAnswered(q1), isFalse);
      expect(restored.selectedFor('q2'), ['q2_b']);
      expect(restored.answeredCount, 1);
    });

    test('the quiz rules still apply: no more than max picks', () {
      final draft = jsonEncode({
        'version': quiz.version,
        'selected': {
          'q3': ['q3_a', 'q3_b', 'q3_c'],
        },
      });
      expect(decodeQuizDraft(quiz, draft)!.selectedFor('q3'), hasLength(2));
    });

    test('text without "Something else" picked is dropped', () {
      final draft = jsonEncode({
        'version': quiz.version,
        'selected': {
          'q1': ['q1_a'],
        },
        'otherText': {'q1': 'Nurse'},
      });
      expect(decodeQuizDraft(quiz, draft)!.otherTextFor('q1'), isNull);
    });
  });

  group('resumeStep', () {
    test('is question 1 when nothing is answered', () {
      expect(resumeStep(quiz, const QuizAnswers()), 1);
    });

    test('is the next unanswered question', () {
      final answers = const QuizAnswers().pick(q1, 'q1_a').pick(q2, 'q2_b');
      expect(resumeStep(quiz, answers), 3);
    });

    test('is the first gap, if an earlier question was skipped', () {
      final answers = const QuizAnswers().pick(q1, 'q1_a').pick(q3, 'q3_a');
      expect(resumeStep(quiz, answers), 2);
    });

    test('is the last question when everything is answered', () {
      final answers = const QuizAnswers()
          .pick(q1, 'q1_a')
          .pick(q2, 'q2_b')
          .pick(q3, 'q3_a');
      expect(resumeStep(quiz, answers), quiz.questions.length);
    });
  });
}
