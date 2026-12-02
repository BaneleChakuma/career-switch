import 'dart:async';

import 'package:career_switch/features/quiz/domain/quiz.dart';
import 'package:career_switch/features/quiz/presentation/quiz_session.dart';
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
}
