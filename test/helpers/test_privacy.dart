import 'dart:io';

import 'package:career_switch/features/privacy/data/consent_store.dart';
import 'package:career_switch/features/privacy/domain/consent.dart';
import 'package:career_switch/features/privacy/domain/privacy_content.dart';
import 'package:career_switch/features/privacy/presentation/consent_session.dart';

/// The real privacy wording, read straight from disk (works inside a
/// widget test's fake clock, unlike loading an asset).
PrivacyContent realPrivacyContent() =>
    parsePrivacyContent(File(privacyAssetPath).readAsStringSync());

/// A consent session where the analytics question was already answered
/// "no", so tests that aren't about consent go straight into the quiz.
ConsentSession decidedConsent({
  ConsentStore? store,
  Map<ConsentPurpose, bool> decided = const {ConsentPurpose.analytics: false},
}) {
  final content = realPrivacyContent();
  var record = ConsentRecord();
  for (final MapEntry(:key, :value) in decided.entries) {
    record = record.withDecision(
      key,
      ConsentDecision(
        granted: value,
        policyVersion: content.policyVersion,
        decidedAt: DateTime.utc(2027, 1, 12),
      ),
    );
  }
  return ConsentSession.ready(
    content,
    store ?? InMemoryConsentStore(record),
    record: record,
  );
}
