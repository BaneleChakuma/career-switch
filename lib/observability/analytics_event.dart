/// The only analytics events the app sends (#19), and the rules they must
/// follow (#129). Pure Dart, so the allow-list is unit tested.
///
/// Events carry ids and counts, never answer text, "Something else" text,
/// names or emails. Quiz answers reveal someone's job situation, money
/// pressure and confidence: personal information under POPIA.
library;

class AnalyticsEvent {
  AnalyticsEvent._(this.name, Map<String, Object> properties)
      : properties = Map.unmodifiable(properties) {
    // Fails loudly in debug and in tests if an event breaks the rules.
    assert(
      isAllowedEvent(name, this.properties),
      'Analytics event "$name" breaks the allow-list: ${this.properties}',
    );
  }

  /// The first question opened from Welcome. [resumed] when continuing a
  /// saved quiz.
  factory AnalyticsEvent.quizStarted({required bool resumed}) =>
      AnalyticsEvent._('quiz_started', {'resumed': resumed});

  /// "Next" tapped on a question: which question (its id, not its answer).
  factory AnalyticsEvent.questionAnswered({
    required String questionId,
    required int step,
    required int total,
  }) =>
      AnalyticsEvent._('question_answered', {
        'question_id': questionId,
        'step': step,
        'total': total,
      });

  /// The last question answered.
  factory AnalyticsEvent.quizCompleted({
    required int answered,
    required int total,
  }) =>
      AnalyticsEvent._('quiz_completed', {
        'answered': answered,
        'total': total,
      });

  /// Top matches shown, with the matched role ids in order.
  factory AnalyticsEvent.matchViewed({required List<String> topRoleIds}) =>
      AnalyticsEvent._('match_viewed', {
        if (topRoleIds.isNotEmpty) 'top_role': topRoleIds.first,
        'top_roles': topRoleIds.join(','),
      });

  final String name;
  final Map<String, Object> properties;
}

/// Every event name, with the properties it may carry.
const Map<String, Set<String>> allowedEvents = {
  'quiz_started': {'resumed'},
  'question_answered': {'question_id', 'step', 'total'},
  'quiz_completed': {'answered', 'total'},
  'match_viewed': {'top_role', 'top_roles'},
};

/// Text values must look like ids ("q05", "data,qa,ux"): lowercase letters,
/// digits, "_" and ",". That rules out sentences, names and emails.
final RegExp _idText = RegExp(r'^[a-z0-9_,]{1,80}$');

/// Whether [name] and [properties] follow the rules: a known event, only
/// its own properties, and only numbers, true/false or id-like text.
bool isAllowedEvent(String name, Map<String, Object?> properties) {
  final allowed = allowedEvents[name];
  if (allowed == null) return false;
  for (final MapEntry(:key, :value) in properties.entries) {
    if (!allowed.contains(key)) return false;
    final ok = value is num ||
        value is bool ||
        (value is String && _idText.hasMatch(value));
    if (!ok) return false;
  }
  return true;
}
