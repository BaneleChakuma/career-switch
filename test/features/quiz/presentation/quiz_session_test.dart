import 'dart:async';

import 'package:career_switch/features/quiz/domain/quiz.dart';
import 'package:career_switch/features/quiz/presentation/quiz_session.dart';
import 'package:career_switch/features/quiz/data/quiz_draft_store.dart';
import 'package:career_switch/features/quiz/domain/quiz_answers.dart';
import 'package:career_switch/features/quiz/domain/quiz_draft.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/test_quiz.dart';

void main() {
  test('starts loading, then becomes ready and tells listeners', () async {
    final completer = Completer<Quiz>();
    final session = QuizSession(completer.future);
    addTearDown(session.dispose);
    var notified = 0;
    session.addListener(() => notified++);

    expect(session.status, QuizLoadStatus.loading);
    expect(session.quiz, isNull);

    completer.complete(buildTestQuiz());
    await pumpEventQueue();

    expect(session.status, QuizLoadStatus.ready);
    expect(session.quiz!.questions, hasLength(3));
    expect(notified, 1);
  });

  test('a broken quiz file becomes a failed status, not a crash', () async {
    final session = QuizSession(
      Future.error(const QuizFormatException('Duplicate id "q1"')),
    );
    addTearDown(session.dispose);
    await pumpEventQueue();

    expect(session.status, QuizLoadStatus.failed);
    expect(session.error, isA<QuizFormatException>());
  });

  group('when ready', () {
    late QuizSession session;
    late Quiz quiz;
    setUp(() {
      quiz = buildTestQuiz();
      session = QuizSession.ready(quiz);
    });
    tearDown(() => session.dispose());

    test('pick records the answer and tells listeners', () {
      var notified = 0;
      session.addListener(() => notified++);

      expect(session.pick(quiz.questions[0], 'q1_b'), isTrue);
      expect(session.answers.selectedFor('q1'), ['q1_b']);
      expect(notified, 1);
    });

    test('pick past a multi max is refused and changes nothing', () {
      final multi = quiz.questions[2];
      session
        ..pick(multi, 'q3_a')
        ..pick(multi, 'q3_b');
      var notified = 0;
      session.addListener(() => notified++);

      expect(session.pick(multi, 'q3_c'), isFalse);
      expect(session.answers.selectedFor('q3'), ['q3_a', 'q3_b']);
      expect(notified, 0);
    });

    test('reset clears every answer', () {
      session.pick(quiz.questions[0], 'q1_a');
      session.reset();
      expect(session.answers.answeredCount, 0);
    });

    test('setOtherText saves the "Something else" text (#120)', () {
      final question = quiz.questions[0];
      session.pick(question, 'q1_c');
      var notified = 0;
      session.addListener(() => notified++);

      session.setOtherText(question, 'Nurse');
      expect(session.answers.otherTextFor('q1'), 'Nurse');
      expect(notified, 1);
    });

    test('reset clears the "Something else" text too', () {
      final question = quiz.questions[0];
      session
        ..pick(question, 'q1_c')
        ..setOtherText(question, 'Nurse')
        ..reset();
      expect(session.answers.otherTextFor('q1'), isNull);
    });
  });

  /// #121: answers are saved on the phone as you go.
  group('saving progress', () {
    late Quiz quiz;
    late InMemoryQuizDraftStore store;
    setUp(() {
      quiz = buildTestQuiz();
      store = InMemoryQuizDraftStore();
    });

    Future<QuizSession> load() async {
      final session = QuizSession(Future.value(quiz), store: store);
      addTearDown(session.dispose);
      // Let the quiz and the saved draft load.
      await pumpEventQueue();
      return session;
    }

    test('each answer is saved straight away', () async {
      final session = await load();
      session.pick(quiz.questions[0], 'q1_b');
      await pumpEventQueue();

      final restored = decodeQuizDraft(quiz, store.saved!)!;
      expect(restored.selectedFor('q1'), ['q1_b']);
    });

    test('the "Something else" text is saved too', () async {
      final session = await load();
      session
        ..pick(quiz.questions[0], 'q1_c')
        ..setOtherText(quiz.questions[0], 'Chef');
      await pumpEventQueue();

      expect(decodeQuizDraft(quiz, store.saved!)!.otherTextFor('q1'), 'Chef');
    });

    test('a saved draft is restored when the app starts', () async {
      store.saved = encodeQuizDraft(
        quiz,
        const QuizAnswers().pick(quiz.questions[0], 'q1_a'),
      );
      final session = await load();

      expect(session.status, QuizLoadStatus.ready);
      expect(session.answers.selectedFor('q1'), ['q1_a']);
      expect(session.hasUnfinishedQuiz, isTrue);
      expect(session.resumeStep, 2);
    });

    test('a draft from older content is thrown away', () async {
      store.saved = '{"version": 0, "selected": {"q1": ["q1_a"]}}';
      final session = await load();

      expect(session.answers.answeredCount, 0);
      expect(session.hasUnfinishedQuiz, isFalse);
      expect(store.saved, isNull);
    });

    test('a store that fails to read still lets the quiz start', () async {
      final session = QuizSession(
        Future.value(quiz),
        store: _BrokenStore(),
      );
      addTearDown(session.dispose);
      await pumpEventQueue();

      expect(session.status, QuizLoadStatus.ready);
      expect(session.answers.answeredCount, 0);
      // Saving fails quietly too.
      expect(session.pick(quiz.questions[0], 'q1_a'), isTrue);
    });

    test('finishing clears the draft but keeps the answers', () async {
      final session = await load();
      session.pick(quiz.questions[0], 'q1_a');
      session.finish();
      await pumpEventQueue();

      expect(store.saved, isNull);
      expect(session.answers.selectedFor('q1'), ['q1_a']);
      expect(session.hasUnfinishedQuiz, isFalse);
    });

    test('changing an answer after finishing saves a draft again', () async {
      final session = await load();
      session
        ..pick(quiz.questions[0], 'q1_a')
        ..finish()
        ..pick(quiz.questions[0], 'q1_b');
      await pumpEventQueue();

      expect(store.saved, isNotNull);
      expect(session.hasUnfinishedQuiz, isTrue);
    });

    test('starting again clears the draft', () async {
      final session = await load();
      session.pick(quiz.questions[0], 'q1_a');
      session.reset();
      await pumpEventQueue();

      expect(store.saved, isNull);
      expect(session.hasUnfinishedQuiz, isFalse);
    });
  });
  group('retaking the quiz (#119)', () {
    late QuizSession session;
    late Quiz quiz;

    void answerAll() {
      for (final question in quiz.questions) {
        session.pick(question, question.options.first.id);
      }
    }

    setUp(() {
      quiz = buildTestQuiz();
      session = QuizSession.ready(quiz);
    });
    tearDown(() => session.dispose());

    test('starts with no answers, but the old results stay for matches', () {
      answerAll();
      session.finish();
      final finished = session.answers;

      session.retake();

      expect(session.answers.answeredCount, 0);
      expect(session.isRetaking, isTrue);
      expect(session.resultAnswers, same(finished));
    });

    test('finishing the retake replaces the old results', () {
      answerAll();
      session.finish();

      session.retake();
      final question = quiz.questions.first;
      session.pick(question, question.options.last.id);
      expect(
        session.resultAnswers.answeredCount,
        quiz.questions.length,
        reason: 'still the old results while unfinished',
      );

      session.finish();

      expect(session.isRetaking, isFalse);
      expect(session.resultAnswers, same(session.answers));
      expect(session.resultAnswers.answeredCount, 1);
    });

    test('with no finished quiz, results are just the current answers', () {
      final question = quiz.questions.first;
      session.pick(question, question.options.first.id);

      session.retake();

      expect(session.isRetaking, isFalse);
      expect(session.resultAnswers.answeredCount, 0);
    });

    test('reset forgets the old results too (used by log out)', () {
      answerAll();
      session.finish();
      session.retake();

      session.reset();

      expect(session.isRetaking, isFalse);
      expect(session.resultAnswers.answeredCount, 0);
    });
  });
}

class _BrokenStore implements QuizDraftStore {
  @override
  Future<String?> read() async => throw StateError('storage is broken');

  @override
  Future<void> write(String draft) async =>
      throw StateError('storage is broken');

  @override
  Future<void> clear() async => throw StateError('storage is broken');
}
