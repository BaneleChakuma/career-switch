import 'dart:convert';

import 'package:career_switch/features/quiz/domain/quiz.dart';
import 'package:career_switch/features/quiz/domain/quiz_parser.dart';
import 'package:flutter_test/flutter_test.dart';

/// A small valid quiz. Each test gets a fresh copy and breaks one thing, so
/// a failure points at exactly one rule.
///
/// Round-tripped through JSON so every nested map is a
/// `Map<String, dynamic>` (as real decoded JSON is), and tests can put any
/// value into it.
Map<String, dynamic> validJson() =>
    jsonDecode(jsonEncode(_validQuiz)) as Map<String, dynamic>;

const _validQuiz = {
  'version': 1,
  'roles': [
    {'id': 'qa', 'name': 'QA Tester', 'summary': 'Checks apps.'},
    {'id': 'data', 'name': 'Data Analyst', 'summary': 'Reads numbers.'},
  ],
  'sections': [
    {'id': 's1', 'title': 'Why you want to switch'},
    {'id': 's2', 'title': 'Your reality'},
  ],
  'questions': [
    {
      'id': 'q1',
      'section': 's1',
      'type': 'single',
      'text': 'What best describes your work right now?',
      'options': [
        {'id': 'q1_a', 'label': 'Retail'},
        {'id': 'q1_b', 'label': 'Something else', 'other': true},
      ],
    },
    {
      'id': 'q2',
      'section': 's1',
      'type': 'rating',
      'text': 'Test a new app before launch.',
      'hint': 'How would you feel doing this as part of your job?',
      'options': [
        {
          'id': 'q2_a',
          'label': "I'd enjoy it",
          'tags': [
            {'role': 'qa', 'weight': 2},
          ],
        },
        {'id': 'q2_b', 'label': 'Not sure'},
        {'id': 'q2_c', 'label': 'Not for me'},
      ],
    },
    {
      'id': 'q3',
      'section': 's2',
      'type': 'multi',
      'text': 'Which have you done? Pick up to 2.',
      'max': 2,
      'options': [
        {
          'id': 'q3_a',
          'label': 'Kept records',
          'tags': [
            {'role': 'data', 'weight': 1},
          ],
        },
        {
          'id': 'q3_b',
          'label': 'Fixed a phone',
          'tags': [
            {'role': 'qa', 'weight': 1},
          ],
        },
        {'id': 'q3_c', 'label': 'Neither'},
      ],
    },
  ],
};

Map<String, dynamic> question(Map<String, dynamic> json, int i) =>
    (json['questions'] as List)[i] as Map<String, dynamic>;

Map<String, dynamic> option(Map<String, dynamic> json, int q, int o) =>
    (question(json, q)['options'] as List)[o] as Map<String, dynamic>;

/// Expects parsing [json] to fail with a message containing [fragment].
void expectInvalid(Object? json, String fragment) {
  expect(
    () => quizFromJson(json),
    throwsA(
      isA<QuizFormatException>().having(
        (e) => e.message,
        'message',
        contains(fragment),
      ),
    ),
  );
}

void main() {
  group('parsing a valid quiz', () {
    late Quiz quiz;
    setUp(() => quiz = quizFromJson(validJson()));

    test('reads the version, roles and sections in order', () {
      expect(quiz.version, 1);
      expect(quiz.roles.map((r) => r.id), ['qa', 'data']);
      expect(quiz.roles.first.name, 'QA Tester');
      expect(quiz.roles.first.summary, 'Checks apps.');
      expect(quiz.sections.map((s) => s.title), [
        'Why you want to switch',
        'Your reality',
      ]);
    });

    test('reads each question type, text and section', () {
      expect(quiz.questions.map((q) => q.type), [
        QuestionType.single,
        QuestionType.rating,
        QuestionType.multi,
      ]);
      expect(quiz.questions.first.text, startsWith('What best describes'));
      expect(quiz.sectionOf(quiz.questions[2]).title, 'Your reality');
    });

    test('hint is optional', () {
      expect(quiz.questions[0].hint, isNull);
      expect(quiz.questions[1].hint, startsWith('How would you feel'));
    });

    test('multi has a max; single and rating allow one pick', () {
      expect(quiz.questions[2].maxPicks, 2);
      expect(quiz.questions[0].maxPicks, 1);
      expect(quiz.questions[1].maxPicks, 1);
      expect(quiz.questions[2].isMulti, isTrue);
      expect(quiz.questions[1].isMulti, isFalse);
    });

    test('options carry weighted role tags', () {
      final enjoy = quiz.questions[1].options[0];
      expect(enjoy.tags.single.role, 'qa');
      expect(enjoy.tags.single.weight, 2);
      expect(enjoy.weightFor('qa'), 2);
      expect(enjoy.weightFor('data'), 0);

      final notSure = quiz.questions[1].options[1];
      expect(
        notSure.tags,
        isEmpty,
        reason: 'untagged options count for nothing',
      );
      expect(notSure.weightFor('qa'), 0);
    });

    test('one option can count towards several roles (#150)', () {
      final json = validJson();
      option(json, 2, 0)['tags'] = [
        {'role': 'data', 'weight': 2},
        {'role': 'qa', 'weight': 1},
      ];
      final records = quizFromJson(json).questions[2].options[0];
      expect(records.weightFor('data'), 2);
      expect(records.weightFor('qa'), 1);
      expect(() => records.tags.clear(), throwsUnsupportedError);
    });

    test('an option can be marked as "other"', () {
      expect(quiz.questions[0].options[1].other, isTrue);
      expect(quiz.questions[0].options[0].other, isFalse);
      expect(quiz.questions[0].otherOption?.id, 'q1_b');
      expect(quiz.questions[1].otherOption, isNull);
    });

    test('questions can be found by id', () {
      expect(quiz.questionById('q2').type, QuestionType.rating);
      expect(() => quiz.questionById('nope'), throwsArgumentError);
    });

    test('the lists cannot be changed by screens', () {
      expect(() => quiz.questions.clear(), throwsUnsupportedError);
      expect(() => quiz.questions[0].options.clear(), throwsUnsupportedError);
    });
  });

  group('parseQuiz (from text)', () {
    test('parses a JSON string', () {
      expect(parseQuiz(jsonEncode(validJson())).questions, hasLength(3));
    });

    test('broken JSON fails with a clear error', () {
      expect(
        () => parseQuiz('{"version": 1,'),
        throwsA(
          isA<QuizFormatException>().having(
            (e) => e.message,
            'message',
            contains('not valid JSON'),
          ),
        ),
      );
    });
  });

  group('invalid content fails with a clear error', () {
    test('the top level must be an object', () {
      expectInvalid([], 'top level');
    });

    test('version is required and must be a whole number', () {
      expectInvalid(validJson()..remove('version'), 'version');
      expectInvalid(validJson()..['version'] = '1', 'version');
    });

    test('roles, sections and questions are required lists', () {
      expectInvalid(validJson()..remove('roles'), 'roles');
      expectInvalid(validJson()..['sections'] = {}, 'sections');
      expectInvalid(validJson()..['questions'] = [], 'questions');
    });

    test('question text is required', () {
      final json = validJson();
      question(json, 0).remove('text');
      expectInvalid(json, 'q1');
    });

    test('question ids are unique', () {
      final json = validJson();
      question(json, 1)['id'] = 'q1';
      expectInvalid(json, 'Duplicate id "q1"');
    });

    test('option ids are unique across the whole file', () {
      final json = validJson();
      option(json, 1, 0)['id'] = 'q1_a';
      expectInvalid(json, 'Duplicate id "q1_a"');
    });

    test('section and role ids are unique', () {
      final json = validJson();
      (json['sections'] as List).add({'id': 's1', 'title': 'Again'});
      expectInvalid(json, 'Duplicate id "s1"');

      final roles = validJson();
      (roles['roles'] as List).add({'id': 'qa', 'name': 'x', 'summary': 'y'});
      expectInvalid(roles, 'Duplicate id "qa"');
    });

    test("every question's section exists", () {
      final json = validJson();
      question(json, 0)['section'] = 'missing';
      expectInvalid(json, 'unknown section "missing"');
    });

    test("every tag's role exists", () {
      final json = validJson();
      option(json, 1, 0)['tags'] = [
        {'role': 'chef', 'weight': 1},
      ];
      expectInvalid(json, 'q2_a: unknown role "chef"');
    });

    test('type must be single, multi or rating', () {
      final json = validJson();
      question(json, 0)['type'] = 'slider';
      expectInvalid(json, 'type "slider"');
    });

    test('multi needs a max', () {
      final json = validJson();
      question(json, 2).remove('max');
      expectInvalid(json, 'q3: multi questions need a "max"');
    });

    test('max must be between 1 and the number of options', () {
      final zero = validJson();
      question(zero, 2)['max'] = 0;
      expectInvalid(zero, 'q3: "max"');

      final tooMany = validJson();
      question(tooMany, 2)['max'] = 4;
      expectInvalid(tooMany, 'q3: "max"');
    });

    test('max is only allowed on multi questions', () {
      final json = validJson();
      question(json, 0)['max'] = 1;
      expectInvalid(json, 'q1: only multi questions have a "max"');
    });

    test('every question has at least 2 options', () {
      final json = validJson();
      (question(json, 0)['options'] as List).removeLast();
      expectInvalid(json, 'q1: needs at least 2 options');
    });

    test('a tag weight is a whole number from 1 to 3', () {
      for (final bad in [0, 4, '2', null]) {
        final json = validJson();
        option(json, 1, 0)['tags'] = [
          {'role': 'qa', 'weight': bad},
        ];
        expectInvalid(
          json,
          'q2_a: "weight" must be a whole number from 1 to 3',
        );
      }
    });

    test('tags must be a list of objects', () {
      final json = validJson();
      option(json, 1, 0)['tags'] = {'role': 'qa', 'weight': 1};
      expectInvalid(json, 'q2_a: "tags" must be a list');

      final notObjects = validJson();
      option(notObjects, 1, 0)['tags'] = ['qa'];
      expectInvalid(notObjects, 'q2_a: each tag must be an object');
    });

    test('a role is tagged at most once per option', () {
      final json = validJson();
      option(json, 1, 0)['tags'] = [
        {'role': 'qa', 'weight': 1},
        {'role': 'qa', 'weight': 2},
      ];
      expectInvalid(json, 'q2_a: role "qa" is tagged twice');
    });

    test('the old single-role format is refused with a hint', () {
      for (final key in ['role', 'weight']) {
        final json = validJson();
        option(json, 1, 0)[key] = key == 'role' ? 'qa' : 2;
        expectInvalid(json, 'q2_a: "$key" is the old format. Use "tags"');
      }
    });

    test('other must be true or false', () {
      final json = validJson();
      option(json, 0, 1)['other'] = 'yes';
      expectInvalid(json, 'q1_b: "other"');
    });

    test('a question has at most one "other" option', () {
      final json = validJson();
      option(json, 0, 0)['other'] = true;
      expectInvalid(json, 'q1: only one option can be "other"');
    });
  });
}
