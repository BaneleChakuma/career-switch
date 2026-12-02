/// What the person has agreed to (#18), kept as plain data so it can be
/// tested without Flutter and, once accounts exist, sent with them.
library;

import 'dart:convert';

/// Each purpose is asked separately, as POPIA expects consent to be
/// specific: saying yes to one never implies the other.
enum ConsentPurpose {
  /// Anonymous usage events (PostHog) and crash reports (Sentry).
  analytics,

  /// Storing quiz results and account details on our servers (Supabase,
  /// in the UK).
  saveData;

  static ConsentPurpose? fromId(String id) => values.asNameMap()[id];
}

/// One answer to one consent question: yes or no, to which version of the
/// privacy policy, and when.
class ConsentDecision {
  const ConsentDecision({
    required this.granted,
    required this.policyVersion,
    required this.decidedAt,
  });

  final bool granted;
  final int policyVersion;
  final DateTime decidedAt;

  Map<String, Object> toJson() => {
        'granted': granted,
        'policyVersion': policyVersion,
        'decidedAt': decidedAt.toUtc().toIso8601String(),
      };

  @override
  bool operator ==(Object other) =>
      other is ConsentDecision &&
      other.granted == granted &&
      other.policyVersion == policyVersion &&
      other.decidedAt == decidedAt;

  @override
  int get hashCode => Object.hash(granted, policyVersion, decidedAt);
}

/// All decisions so far, by purpose.
class ConsentRecord {
  ConsentRecord([Map<ConsentPurpose, ConsentDecision> decisions = const {}])
      : decisions = Map.unmodifiable(decisions);

  final Map<ConsentPurpose, ConsentDecision> decisions;

  ConsentDecision? decisionFor(ConsentPurpose purpose) => decisions[purpose];

  /// Whether to ask about [purpose]: never asked, or asked under an older
  /// policy. A new policy version means asking again.
  bool needsAsking(ConsentPurpose purpose, int policyVersion) {
    final decision = decisions[purpose];
    return decision == null || decision.policyVersion < policyVersion;
  }

  /// Yes, to the current policy. Anything else (no, not asked yet, or a
  /// yes to an older policy) counts as no.
  bool allows(ConsentPurpose purpose, int policyVersion) {
    final decision = decisions[purpose];
    return decision != null &&
        decision.granted &&
        decision.policyVersion >= policyVersion;
  }

  ConsentRecord withDecision(
    ConsentPurpose purpose,
    ConsentDecision decision,
  ) =>
      ConsentRecord({...decisions, purpose: decision});

  String encode() => jsonEncode({
        for (final MapEntry(:key, :value) in decisions.entries)
          key.name: value.toJson(),
      });

  /// Reads what [encode] wrote. Anything unreadable is dropped, so a broken
  /// record means asking again, never assuming a yes.
  static ConsentRecord decode(String? source) {
    if (source == null) return ConsentRecord();
    final Object? json;
    try {
      json = jsonDecode(source);
    } on FormatException {
      return ConsentRecord();
    }
    if (json is! Map<String, Object?>) return ConsentRecord();
    final decisions = <ConsentPurpose, ConsentDecision>{};
    for (final MapEntry(:key, :value) in json.entries) {
      final purpose = ConsentPurpose.fromId(key);
      if (purpose == null || value is! Map<String, Object?>) continue;
      final granted = value['granted'];
      final version = value['policyVersion'];
      final at = DateTime.tryParse('${value['decidedAt']}');
      if (granted is! bool || version is! int || at == null) continue;
      decisions[purpose] = ConsentDecision(
        granted: granted,
        policyVersion: version,
        decidedAt: at,
      );
    }
    return ConsentRecord(decisions);
  }
}
