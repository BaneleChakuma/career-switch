/// The consent questions and privacy policy (#18), from
/// assets/legal/privacy.json. Pure Dart, so it is parsed and tested
/// without Flutter.
library;

import 'dart:convert';

class ConsentSheetCopy {
  const ConsentSheetCopy({
    required this.title,
    required this.body,
    required this.accept,
    required this.decline,
    this.note,
    this.declined,
  });

  final String title;
  final String body;
  final String accept;
  final String decline;

  /// A line under the buttons, if any.
  final String? note;

  /// Shown after "decline", if any.
  final String? declined;
}

class PolicySection {
  PolicySection({required this.heading, required List<String> paragraphs})
      : paragraphs = List.unmodifiable(paragraphs);

  final String heading;
  final List<String> paragraphs;
}

class PrivacyContent {
  PrivacyContent({
    required this.policyVersion,
    required this.updated,
    required this.responsibleParty,
    required this.contactEmail,
    required this.contactMissing,
    required this.privacyLink,
    required this.analyticsSheet,
    required this.saveSheet,
    required this.policyTitle,
    required List<PolicySection> sections,
  }) : _sections = sections;

  /// Raise this whenever what we collect changes: everyone is asked again.
  final int policyVersion;
  final String updated;
  final String responsibleParty;

  /// Empty until a privacy address exists. Release builds refuse to ship
  /// without it (tool/check_release_content.dart).
  final String contactEmail;
  final String contactMissing;

  /// The label of links to the policy.
  final String privacyLink;
  final ConsentSheetCopy analyticsSheet;
  final ConsentSheetCopy saveSheet;
  final String policyTitle;
  final List<PolicySection> _sections;

  /// The policy, with {responsibleParty}, {contact}, {updated} and
  /// {version} filled in.
  List<PolicySection> get sections => [
        for (final section in _sections)
          PolicySection(
            heading: section.heading,
            paragraphs: [for (final p in section.paragraphs) _fill(p)],
          ),
      ];

  String _fill(String text) => text
      .replaceAll('{responsibleParty}', responsibleParty)
      .replaceAll(
        '{contact}',
        contactEmail.isEmpty ? contactMissing : contactEmail,
      )
      .replaceAll('{updated}', updated)
      .replaceAll('{version}', '$policyVersion');
}

/// Parses [source]. Throws a [FormatException] naming what is wrong.
PrivacyContent parsePrivacyContent(String source) {
  final root = _map(jsonDecode(source), 'the file');
  final version = root['policyVersion'];
  if (version is! int || version < 1) {
    throw const FormatException('policyVersion must be a whole number from 1');
  }
  final contact = root['contactEmail'];
  if (contact is! String) {
    throw const FormatException('contactEmail must be text (may be empty)');
  }
  if (contact.isNotEmpty &&
      !RegExp(r'^[^@\s]+@[^@\s]+\.\w+$').hasMatch(contact)) {
    throw const FormatException('contactEmail is not an email address');
  }

  ConsentSheetCopy sheet(String key) {
    final map = _map(root[key], key);
    return ConsentSheetCopy(
      title: _text(map, 'title', '$key.'),
      body: _text(map, 'body', '$key.'),
      accept: _text(map, 'accept', '$key.'),
      decline: _text(map, 'decline', '$key.'),
      note: map['note'] == null ? null : _text(map, 'note', '$key.'),
      declined:
          map['declined'] == null ? null : _text(map, 'declined', '$key.'),
    );
  }

  final policy = _map(root['policy'], 'policy');
  final rawSections = policy['sections'];
  if (rawSections is! List<Object?> || rawSections.isEmpty) {
    throw const FormatException('policy.sections must be a non-empty list');
  }

  return PrivacyContent(
    policyVersion: version,
    updated: _text(root, 'updated'),
    responsibleParty: _text(root, 'responsibleParty'),
    contactEmail: contact,
    contactMissing: _text(root, 'contactMissing'),
    privacyLink: _text(root, 'privacyLink'),
    analyticsSheet: sheet('analyticsSheet'),
    saveSheet: sheet('saveSheet'),
    policyTitle: _text(policy, 'title', 'policy.'),
    sections: [
      for (final (i, raw) in rawSections.indexed)
        () {
          final where = 'policy.sections[$i]';
          final section = _map(raw, where);
          final paragraphs = section['paragraphs'];
          if (paragraphs is! List<Object?> || paragraphs.isEmpty) {
            throw FormatException('$where.paragraphs must be a non-empty list');
          }
          return PolicySection(
            heading: _text(section, 'heading', '$where.'),
            paragraphs: [
              for (final (j, p) in paragraphs.indexed)
                if (p is String && p.trim().isNotEmpty)
                  p
                else
                  throw FormatException('$where.paragraphs[$j] is empty'),
            ],
          );
        }(),
    ],
  );
}

Map<String, Object?> _map(Object? json, String what) {
  if (json is Map<String, Object?>) return json;
  throw FormatException('$what must be an object');
}

String _text(Map<String, Object?> map, String key, [String prefix = '']) {
  final value = map[key];
  if (value is String && value.trim().isNotEmpty) return value;
  throw FormatException('$prefix$key is missing or empty');
}
