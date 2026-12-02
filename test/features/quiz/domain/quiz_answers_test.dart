import 'package:career_switch/features/quiz/domain/quiz.dart';
import 'package:career_switch/features/quiz/domain/quiz_answers.dart';
import 'package:flutter_test/flutter_test.dart';

QuizQuestion makeQuestion(
  String id,
  QuestionType type, {
  int optionCount = 4,
  int? max,
}) =>
    QuizQuestion(
      id: id,
      sectionId: 's1',
      type: type,
      text: 'Question $id',
      max: max,
      options: [
        for (var i = 0; i < optionCount; i++)
          QuizOption(id: '${id}_$i', label: 'Option $i'),
      ],
    );

void main() {
  final single = makeQuestion('single', QuestionType.single);
  final rating = makeQuestion('rating', QuestionType.rating, optionCount: 3);
  final multi = makeQuestion('multi', QuestionType.multi, max: 2);

  test('starts with nothing answered', () {
    const answers = QuizAnswers();
    expect(answers.isAnswered(single), isFalse);
    expect(answers.selectedFor(single.id), isEmpty);
    expect(answers.answeredCount, 0);
  });

  group('single and rating questions', () {
    for (final question in [single, rating]) {
      test('${question.type.name}: picking replaces the earlier pick', () {
        final answers = const QuizAnswers()
            .pick(question, '${question.id}_0')
            .pick(question, '${question.id}_1');

        expect(answers.selectedFor(question.id), ['${question.id}_1']);
        expect(answers.isSelected(question.id, '${question.id}_0'), isFalse);
        expect(answers.isAnswered(question), isTrue);
      });

      test('${question.type.name}: picking the same option keeps it', () {
        final answers = const QuizAnswers()
            .pick(question, '${question.id}_0')
            .pick(question, '${question.id}_0');

        expect(answers.selectedFor(question.id), ['${question.id}_0']);
      });
    }
  });

  group('multi questions', () {
    test('picking toggles options on and off', () {
      var answers = const QuizAnswers().pick(multi, 'multi_0');
      answers = answers.pick(multi, 'multi_1');
      expect(answers.selectedFor(multi.id), ['multi_0', 'multi_1']);

      answers = answers.pick(multi, 'multi_0');
      expect(answers.selectedFor(multi.id), ['multi_1']);
    });

    test('cannot pick more than max', () {
      final full =
          const QuizAnswers().pick(multi, 'multi_0').pick(multi, 'multi_1');
      expect(full.isFull(multi), isTrue);
      expect(full.canPick(multi, 'multi_2'), isFalse);

      final after = full.pick(multi, 'multi_2');
      expect(after.selectedFor(multi.id), ['multi_0', 'multi_1']);
    });

    test('a selected option can still be removed when full', () {
      final full =
          const QuizAnswers().pick(multi, 'multi_0').pick(multi, 'multi_1');
      expect(full.canPick(multi, 'multi_0'), isTrue);
      expect(full.pick(multi, 'multi_0').selectedFor(multi.id), ['multi_1']);
    });

    test('unticking everything means unanswered again', () {
      final answers =
          const QuizAnswers().pick(multi, 'multi_0').pick(multi, 'multi_0');
      expect(answers.isAnswered(multi), isFalse);
      expect(answers.answeredCount, 0);
    });
  });

  test('answers to other questions are kept', () {
    final answers = const QuizAnswers()
        .pick(single, 'single_2')
        .pick(multi, 'multi_1')
        .pick(rating, 'rating_0');

    expect(answers.selectedFor(single.id), ['single_2']);
    expect(answers.selectedFor(multi.id), ['multi_1']);
    expect(answers.answeredCount, 3);
  });

  test('is immutable: pick returns a new value and leaves the old one', () {
    const before = QuizAnswers();
    final after = before.pick(single, 'single_0');

    expect(before.isAnswered(single), isFalse);
    expect(after.isAnswered(single), isTrue);
    expect(
      () => after.selectedFor(single.id).add('x'),
      throwsUnsupportedError,
    );
  });

  test('picking an option that is not in the question is an error', () {
    expect(
      () => const QuizAnswers().pick(single, 'multi_0'),
      throwsArgumentError,
    );
  });
}
