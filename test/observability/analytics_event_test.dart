import 'package:career_switch/observability/analytics_event.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the four funnel events, with ids and counts only', () {
    final events = [
      AnalyticsEvent.quizStarted(resumed: false),
      AnalyticsEvent.questionAnswered(questionId: 'q05', step: 5, total: 36),
      AnalyticsEvent.quizCompleted(answered: 36, total: 36),
      AnalyticsEvent.matchViewed(topRoleIds: ['data', 'qa', 'ux']),
    ];
    expect(events.map((e) => e.name), [
      'quiz_started',
      'question_answered',
      'quiz_completed',
      'match_viewed',
    ]);
    for (final event in events) {
      expect(isAllowedEvent(event.name, event.properties), isTrue);
    }
    expect(events.last.properties, {
      'top_role': 'data',
      'top_roles': 'data,qa,ux',
    });
  });

  group('the allow-list refuses', () {
    test('an unknown event', () {
      expect(isAllowedEvent('answer_chosen', {}), isFalse);
    });

    test('a property the event does not have', () {
      expect(
        isAllowedEvent('quiz_started', {'resumed': true, 'answer': 'q01_a'}),
        isFalse,
      );
    });

    for (final text in [
      "I'm unhappy where I am", // answer text
      'Nurse', // "Something else" text
      'thandi@example.com', // an email
      'Thandi Mokoena', // a name
      '',
    ]) {
      test('text that is not an id: "$text"', () {
        expect(
          isAllowedEvent('question_answered', {'question_id': text}),
          isFalse,
        );
      });
    }

    test('anything that is not a number, true/false or text', () {
      expect(
        isAllowedEvent('quiz_completed', {
          'answered': ['q01_a'],
        }),
        isFalse,
      );
    });
  });

  test('building an event that breaks the rules fails in debug', () {
    expect(
      () => AnalyticsEvent.questionAnswered(
        questionId: 'What do you do?',
        step: 1,
        total: 36,
      ),
      throwsA(isA<AssertionError>()),
    );
  });
}
