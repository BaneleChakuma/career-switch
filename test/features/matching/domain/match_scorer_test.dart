import 'package:career_switch/features/matching/domain/match_scorer.dart';
import 'package:career_switch/features/quiz/domain/quiz.dart';
import 'package:career_switch/features/quiz/domain/quiz_answers.dart';
import 'package:flutter_test/flutter_test.dart';

/// A small quiz built so the numbers are easy to check by hand.
///
/// Most points each role can earn:
/// - qa: q1 (1) + q2 (2) + q3 (1) = 4
/// - data: q1 (1) + q3 best 2 picks (1 + 1) = 3
/// - ux: q1 (1) = 1
/// - cyber: nothing tags it, so 0
Quiz _quiz() => Quiz(
      version: 1,
      roles: const [
        QuizRole(id: 'qa', name: 'QA Tester', summary: ''),
        QuizRole(id: 'data', name: 'Data Analyst', summary: ''),
        QuizRole(id: 'ux', name: 'UX Designer', summary: ''),
        QuizRole(id: 'cyber', name: 'Cybersecurity Analyst', summary: ''),
      ],
      sections: const [QuizSection(id: 's', title: 'Section')],
      questions: [
        QuizQuestion(
          id: 'q1',
          sectionId: 's',
          type: QuestionType.single,
          text: 'Pick one',
          options: const [
            QuizOption(id: 'q1_qa', label: 'qa', tags: [RoleTag('qa', 1)]),
            QuizOption(
              id: 'q1_data',
              label: 'data',
              tags: [RoleTag('data', 1)],
            ),
            QuizOption(id: 'q1_ux', label: 'ux', tags: [RoleTag('ux', 1)]),
            QuizOption(id: 'q1_none', label: 'none'),
          ],
        ),
        QuizQuestion(
          id: 'q2',
          sectionId: 's',
          type: QuestionType.rating,
          text: 'Rate it',
          options: const [
            QuizOption(
              id: 'q2_yes',
              label: 'yes',
              tags: [RoleTag('qa', 2)],
            ),
            QuizOption(id: 'q2_no', label: 'no'),
          ],
        ),
        QuizQuestion(
          id: 'q3',
          sectionId: 's',
          type: QuestionType.multi,
          text: 'Pick up to 2',
          max: 2,
          options: const [
            QuizOption(id: 'q3_qa', label: 'qa', tags: [RoleTag('qa', 1)]),
            QuizOption(
              id: 'q3_data1',
              label: 'data 1',
              tags: [RoleTag('data', 1)],
            ),
            QuizOption(
              id: 'q3_data2',
              label: 'data 2',
              tags: [RoleTag('data', 1)],
            ),
            QuizOption(
              id: 'q3_data3',
              label: 'data 3',
              tags: [RoleTag('data', 1)],
            ),
          ],
        ),
      ],
    );

QuizAnswers _answer(Quiz quiz, List<String> optionIds) {
  var answers = const QuizAnswers();
  for (final optionId in optionIds) {
    final question = quiz.questions.firstWhere((q) => q.hasOption(optionId));
    answers = answers.pick(question, optionId);
  }
  return answers;
}

Map<String, int> _scores(List<RoleMatch> matches) =>
    {for (final m in matches) m.role.id: m.score};

List<String> _order(List<RoleMatch> matches) =>
    [for (final m in matches) m.role.id];

void main() {
  final quiz = _quiz();

  group('maxPointsByRole', () {
    test('single and rating count the best option, multi the best max', () {
      expect(maxPointsByRole(quiz), {'qa': 4, 'data': 3, 'ux': 1, 'cyber': 0});
    });
  });

  group('scoreMatches', () {
    test('returns every role, even with no answers', () {
      final matches = scoreMatches(quiz, const QuizAnswers());
      expect(_order(matches), ['qa', 'data', 'ux', 'cyber']);
      expect(matches.every((m) => m.score == 0), isTrue);
    });

    test("score is points earned out of the role's most possible, 0-100", () {
      // qa: 1 + 2 = 3 of 4 (75). data: 2 of 3 (67). ux: 0 of 1.
      final answers =
          _answer(quiz, ['q1_qa', 'q2_yes', 'q3_data1', 'q3_data2']);
      expect(
        _scores(scoreMatches(quiz, answers)),
        {'qa': 75, 'data': 67, 'ux': 0, 'cyber': 0},
      );
    });

    test('a role with few questions is not disadvantaged', () {
      // ux can only ever earn 1 point. Earning it is a full 100, ahead of
      // data's 2 points out of 3.
      final answers = _answer(quiz, ['q1_ux', 'q3_data1', 'q3_data2']);
      final matches = scoreMatches(quiz, answers);
      expect(_scores(matches), containsPair('ux', 100));
      expect(_order(matches).first, 'ux');
    });

    test('every pick counts once and scores stay within 0-100', () {
      final answers = _answer(
        quiz,
        ['q1_qa', 'q2_yes', 'q3_qa', 'q3_data1'],
      );
      for (final match in scoreMatches(quiz, answers)) {
        expect(match.score, inInclusiveRange(0, 100), reason: match.role.id);
      }
      expect(_scores(scoreMatches(quiz, answers))['qa'], 100);
    });

    test('options with no role add nothing', () {
      final answers = _answer(quiz, ['q1_none', 'q2_no']);
      expect(
        scoreMatches(quiz, answers).every((m) => m.score == 0),
        isTrue,
      );
    });

    test('sorted by score, highest first', () {
      final answers = _answer(quiz, ['q1_data', 'q3_data1', 'q2_yes']);
      // data 3/3 = 100, qa 2/4 = 50, ux 0, cyber 0.
      expect(_order(scoreMatches(quiz, answers)), [
        'data',
        'qa',
        'ux',
        'cyber',
      ]);
    });

    test('roles with the same score keep the content file order', () {
      final matches = scoreMatches(quiz, _answer(quiz, ['q1_none']));
      expect(_order(matches), ['qa', 'data', 'ux', 'cyber']);
    });

    test('the same answers always give the same result', () {
      final answers = _answer(quiz, ['q1_qa', 'q3_data1']);
      final first = scoreMatches(quiz, answers);
      for (var i = 0; i < 5; i++) {
        final again = scoreMatches(quiz, answers);
        expect(_order(again), _order(first));
        expect(_scores(again), _scores(first));
      }
    });
  });

  group('fit labels', () {
    test('the top 3 are Best fit, Strong fit and Worth exploring', () {
      final answers = _answer(quiz, ['q1_qa', 'q2_yes', 'q3_data1']);
      final matches = scoreMatches(quiz, answers);
      final fits = [for (final m in matches) m.fit];
      expect(fits, [
        MatchFit.best,
        MatchFit.strong,
        MatchFit.worthExploring,
        null,
      ]);
    });

    test('each fit has the label shown on the matches screen', () {
      expect(MatchFit.best.label, 'Best fit');
      expect(MatchFit.strong.label, 'Strong fit');
      expect(MatchFit.worthExploring.label, 'Worth exploring');
    });
  });

  group('multi-role tags (#150)', () {
    // One option counts for qa (2) and data (1); the other only for data.
    Quiz quiz({QuestionType type = QuestionType.single, int? max}) => Quiz(
          version: 1,
          roles: const [
            QuizRole(id: 'qa', name: 'QA Tester', summary: ''),
            QuizRole(id: 'data', name: 'Data Analyst', summary: ''),
          ],
          sections: const [QuizSection(id: 's', title: 'Section')],
          questions: [
            QuizQuestion(
              id: 'q1',
              sectionId: 's',
              type: type,
              max: max,
              text: 'Pick',
              options: const [
                QuizOption(
                  id: 'both',
                  label: 'both',
                  tags: [RoleTag('qa', 2), RoleTag('data', 1)],
                ),
                QuizOption(
                  id: 'data',
                  label: 'data',
                  tags: [RoleTag('data', 3)],
                ),
              ],
            ),
          ],
        );

    test('one pick adds its weight to every role it tags', () {
      final q = quiz();
      expect(_scores(scoreMatches(q, _answer(q, ['both']))), {
        'qa': 100,
        'data': 33,
      });
    });

    test("a single question's maximum is each role's best option", () {
      expect(maxPointsByRole(quiz()), {'qa': 2, 'data': 3});
    });

    test("a multi question's maximum adds each role's best max options", () {
      expect(
        maxPointsByRole(quiz(type: QuestionType.multi, max: 2)),
        {'qa': 2, 'data': 4},
      );
      final q = quiz(type: QuestionType.multi, max: 2);
      expect(_scores(scoreMatches(q, _answer(q, ['both', 'data']))), {
        'qa': 100,
        'data': 100,
      });
    });
  });
}
