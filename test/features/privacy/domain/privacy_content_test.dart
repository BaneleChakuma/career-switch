import 'dart:convert';
import 'dart:io';

import 'package:career_switch/features/privacy/data/consent_store.dart';
import 'package:career_switch/features/privacy/domain/privacy_content.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> real() =>
    jsonDecode(File(privacyAssetPath).readAsStringSync())
        as Map<String, Object?>;

PrivacyContent parse(Map<String, Object?> json) =>
    parsePrivacyContent(jsonEncode(json));

Matcher failsWith(String text) => throwsA(
      isA<FormatException>()
          .having((e) => e.message, 'message', contains(text)),
    );

void main() {
  test('the real file parses, and every placeholder is filled', () {
    final content = parse(real());
    expect(content.policyVersion, greaterThanOrEqualTo(1));
    final text = [
      for (final s in content.sections) ...[s.heading, ...s.paragraphs],
    ].join('\n');
    expect(text, isNot(contains('{')), reason: 'a placeholder was left');
    expect(text, contains(content.responsibleParty));
  });

  test('the policy says what POPIA needs it to say', () {
    final text = [
      for (final s in parse(real()).sections) ...s.paragraphs,
    ].join('\n');
    for (final must in [
      'London, UK', // where saved data is stored, and that it's abroad
      'Supabase',
      'PostHog',
      'Sentry',
      'never include your name', // what analytics leave out
      'delete', // the right to deletion
      'Information Regulator', // where to complain
    ]) {
      expect(text, contains(must), reason: must);
    }
  });

  test('the consent sheets say where data goes, and never pre-agree', () {
    final content = parse(real());
    expect(content.saveSheet.body, contains('London, UK'));
    expect(content.analyticsSheet.body, contains('never sends your answers'));
    expect(content.saveSheet.declined, isNotNull);
  });

  test('without an email, the contact says one is coming', () {
    final content = parse(real()..['contactEmail'] = '');
    final text = content.sections.expand((s) => s.paragraphs).join();
    expect(text, contains(content.contactMissing));
  });

  test('with an email, the policy shows it', () {
    final content = parse(real()..['contactEmail'] = 'privacy@example.org');
    final text = content.sections.expand((s) => s.paragraphs).join();
    expect(text, contains('privacy@example.org'));
  });

  group('validation', () {
    test('contactEmail must look like an email', () {
      expect(
        () => parse(real()..['contactEmail'] = 'not an email'),
        failsWith('contactEmail'),
      );
    });

    test('policyVersion must be 1 or more', () {
      expect(
        () => parse(real()..['policyVersion'] = 0),
        failsWith('policyVersion'),
      );
    });

    test('a sheet needs its buttons', () {
      final json = real();
      (json['saveSheet']! as Map).remove('decline');
      expect(() => parse(json), failsWith('saveSheet.decline'));
    });

    test('a section needs paragraphs', () {
      final json = real();
      final sections = (json['policy']! as Map)['sections']! as List;
      (sections.first as Map)['paragraphs'] = <String>[];
      expect(() => parse(json), failsWith('policy.sections[0].paragraphs'));
    });
  });
}
