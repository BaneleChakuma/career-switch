import 'package:career_switch/features/privacy/domain/consent.dart';
import 'package:flutter_test/flutter_test.dart';

final at = DateTime.utc(2027, 1, 12, 9, 30);

ConsentDecision yes([int version = 1]) =>
    ConsentDecision(granted: true, policyVersion: version, decidedAt: at);
ConsentDecision no([int version = 1]) =>
    ConsentDecision(granted: false, policyVersion: version, decidedAt: at);

void main() {
  const analytics = ConsentPurpose.analytics;
  const save = ConsentPurpose.saveData;

  test('nothing is allowed before asking', () {
    final record = ConsentRecord();
    expect(record.needsAsking(analytics, 1), isTrue);
    expect(record.allows(analytics, 1), isFalse);
    expect(record.allows(save, 1), isFalse);
  });

  test('each purpose is decided on its own', () {
    final record = ConsentRecord().withDecision(analytics, yes());
    expect(record.allows(analytics, 1), isTrue);
    expect(record.needsAsking(analytics, 1), isFalse);
    expect(record.allows(save, 1), isFalse);
    expect(record.needsAsking(save, 1), isTrue);
  });

  test('a no is remembered, so we do not keep asking', () {
    final record = ConsentRecord().withDecision(analytics, no());
    expect(record.allows(analytics, 1), isFalse);
    expect(record.needsAsking(analytics, 1), isFalse);
  });

  test('a new policy version asks again, and an old yes is not a yes', () {
    final record = ConsentRecord().withDecision(analytics, yes());
    expect(record.needsAsking(analytics, 2), isTrue);
    expect(record.allows(analytics, 2), isFalse);
  });

  test('stores the time and version, and reads them back', () {
    final record = ConsentRecord()
        .withDecision(analytics, yes())
        .withDecision(save, no(2));
    final read = ConsentRecord.decode(record.encode());
    expect(read.decisionFor(analytics), yes());
    expect(read.decisionFor(save), no(2));
    expect(record.encode(), contains('2027-01-12T09:30:00.000Z'));
  });

  group('a broken record means asking again, never a yes', () {
    for (final source in [
      null,
      '',
      'not json',
      '[]',
      '{"analytics": "yes"}',
      '{"analytics": {"granted": "true", "policyVersion": 1, '
          '"decidedAt": "2027-01-12T09:30:00Z"}}',
      '{"analytics": {"granted": true, "policyVersion": 1}}',
      '{"unknown": {"granted": true, "policyVersion": 1, '
          '"decidedAt": "2027-01-12T09:30:00Z"}}',
    ]) {
      test('$source', () {
        final record = ConsentRecord.decode(source);
        expect(record.allows(analytics, 1), isFalse);
        expect(record.needsAsking(analytics, 1), isTrue);
      });
    }
  });
}
