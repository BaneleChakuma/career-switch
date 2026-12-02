import 'dart:convert';

import 'package:career_switch/features/matching/domain/match_scorer.dart';
import 'package:career_switch/features/matching/domain/results_copy.dart';
import 'package:career_switch/features/quiz/domain/quiz_answers.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/test_quiz.dart';

Map<String, Object?> _valid() => {
      'title': 'Your top matches',
      'fitLabels': {
        'best': 'Best fit',
        'strong': 'Strong fit',
        'worthExploring': 'Worth exploring',
      },
      'tips': [
        {'question': 'q1', 'option': 'q1_a', 'text': 'Bored tip'},
        {'question': 'q1', 'option': 'q1_b', 'text': 'Excited tip'},
      ],
      'defaultTip': 'Default tip',
      'becauseYouChose': 'Because you chose: {answers}',
      'fewAnswers': 'Few answers pointed here.',
      'startPlan': 'Start this plan',
      'seeAll': 'See all roles',
      'seeFewer': 'Show fewer roles',
      'alsoWorthALook': 'Also worth a look',
      'retake': 'Retake the quiz',
      'noResults': {
        'title': 'No results yet',
        'body': 'Answer the quiz first.',
        'action': 'Take the quiz',
      },
    };

ResultsCopy _parse(Map<String, Object?> json) =>
    parseResultsCopy(jsonEncode(json));

void main() {
  test('reads every line', () {
    final copy = _parse(_valid());
    expect(copy.title, 'Your top matches');
    expect(copy.fitLabel(MatchFit.best), 'Best fit');
    expect(copy.fitLabel(MatchFit.strong), 'Strong fit');
    expect(copy.fitLabel(MatchFit.worthExploring), 'Worth exploring');
    expect(copy.startPlan, 'Start this plan');
    expect(copy.seeAll, 'See all roles');
    expect(copy.seeFewer, 'Show fewer roles');
    expect(copy.alsoWorthALook, 'Also worth a look');
    expect(copy.retake, 'Retake the quiz');
    expect(copy.noResultsTitle, 'No results yet');
    expect(copy.noResultsBody, 'Answer the quiz first.');
    expect(copy.noResultsAction, 'Take the quiz');
    expect(copy.tips.map((t) => t.optionId), ['q1_a', 'q1_b']);
  });

  group('tipFor', () {
    final quiz = buildTestQuiz();
    final q1 = quiz.questionById('q1');
    final copy = _parse(_valid());

    test('the first tip whose answer was picked wins', () {
      expect(
        copy.tipFor(const QuizAnswers().pick(q1, 'q1_b')),
        'Excited tip',
      );
      expect(copy.tipFor(const QuizAnswers().pick(q1, 'q1_a')), 'Bored tip');
    });

    test('the default tip when no tip answer was picked', () {
      expect(copy.tipFor(const QuizAnswers()), 'Default tip');
      expect(
        copy.tipFor(const QuizAnswers().pick(q1, 'q1_c')),
        'Default tip',
      );
    });
  });

  group('whyLine', () {
    final copy = _parse(_valid());

    test('quotes each reason', () {
      expect(
        copy.whyLine(['Checking for mistakes', 'Sudoku']),
        'Because you chose: \u201cChecking for mistakes\u201d, \u201cSudoku\u201d',
      );
    });

    test('says so when no answer pointed here', () {
      expect(copy.whyLine([]), 'Few answers pointed here.');
    });
  });

  group('validation', () {
    test('becauseYouChose needs {answers}', () {
      final json = _valid()..['becauseYouChose'] = 'Because you chose';
      expect(
        () => _parse(json),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('{answers}'),
          ),
        ),
      );
    });

    test('rejects text that is not JSON', () {
      expect(() => parseResultsCopy('{'), throwsFormatException);
    });

    for (final key in [
      'title',
      'defaultTip',
      'fewAnswers',
      'startPlan',
      'retake',
    ]) {
      test('$key is required', () {
        expect(
          () => _parse(_valid()..remove(key)),
          throwsA(
            isA<FormatException>()
                .having((e) => e.message, 'message', contains(key)),
          ),
        );
      });
    }

    test('every fit has a label', () {
      final json = _valid();
      (json['fitLabels']! as Map).remove('strong');
      expect(
        () => _parse(json),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('fitLabels.strong'),
          ),
        ),
      );
    });

    test('a tip needs a question, an option and text', () {
      final json = _valid();
      ((json['tips']! as List).first as Map).remove('option');
      expect(
        () => _parse(json),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('tips[0].option'),
          ),
        ),
      );
    });
  });
}
