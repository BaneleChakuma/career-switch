/// Wording for the region step and pay lines, from assets/pay/pay_copy.json.
///
/// The copy lives in an asset, not in widgets, so it can change after
/// tester feedback without touching code. Templates use `{name}`
/// placeholders, filled in here so the wording is unit tested.
library;

import 'dart:convert';

import 'region.dart';
import 'salary.dart';

/// "R8,000": rands with a comma between thousands.
///
/// South African style guides allow a space or a comma; a comma is used
/// here because it never wraps onto a new line.
String formatRand(int amount) {
  final digits = amount.toString();
  final buffer = StringBuffer('R');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// "Dec 2026".
String formatMonth(YearMonth month) =>
    '${_months[month.month - 1]} ${month.year}';

class RegionStepCopy {
  const RegionStepCopy({
    required this.title,
    required this.intro,
    required this.privacyNote,
    required this.continueLabel,
    required this.saveLabel,
    required this.skipLabel,
    required Map<Region, String> regionLabels,
  }) : _regionLabels = regionLabels;

  final String title;
  final String intro;
  final String privacyNote;

  /// On the button after the quiz, which goes on to the matches.
  final String continueLabel;

  /// On the button when changing the region later, which goes back.
  final String saveLabel;
  final String skipLabel;
  final Map<Region, String> _regionLabels;

  String regionLabel(Region region) => _regionLabels[region]!;
}

class PayLinesCopy {
  const PayLinesCopy({
    required String typicalRange,
    required String checkedLine,
    required this.nationalFallbackNote,
    required this.disclaimer,
    required this.comingSoon,
    required String regionLine,
    required this.noRegion,
    required this.changeRegion,
  })  : _typicalRange = typicalRange,
        _checkedLine = checkedLine,
        _regionLine = regionLine;

  final String _typicalRange;
  final String _checkedLine;
  final String _regionLine;

  /// Under the range when it is the national one, because the person's
  /// region has no sourced data (or they chose Remote or Not sure, or
  /// skipped).
  final String nationalFallbackNote;

  /// Always shown with pay.
  final String disclaimer;

  /// Instead of a range when the role isn't sourced yet.
  final String comingSoon;

  /// Region line when no region was chosen.
  final String noRegion;

  /// The link next to the region line.
  final String changeRegion;

  /// "Typical starting pay: about R8,000–R9,000 a month".
  String typicalRange(SalaryRange range) => _typicalRange
      .replaceAll('{low}', formatRand(range.low))
      .replaceAll('{high}', formatRand(range.high));

  /// "Checked Dec 2026 · PayScale, Indeed": each publisher once.
  String checkedLine(SourcedSalary salary) => _checkedLine
      .replaceAll('{month}', formatMonth(salary.checked))
      .replaceAll(
        '{sources}',
        salary.sources.map((s) => s.name).toSet().join(', '),
      );

  /// "Pay for: Gauteng", or [noRegion] when [regionLabel] is null.
  String regionLine(String? regionLabel) => regionLabel == null
      ? noRegion
      : _regionLine.replaceAll('{region}', regionLabel);
}

class PayCopy {
  const PayCopy({required this.regionStep, required this.pay});

  final RegionStepCopy regionStep;
  final PayLinesCopy pay;
}

/// Parses pay_copy.json. Throws a [FormatException] naming the missing or
/// broken string.
PayCopy parsePayCopy(String source) {
  final root = _map(jsonDecode(source), 'the file');
  final step = _map(root['regionStep'], 'regionStep');
  final pay = _map(root['pay'], 'pay');
  final regions = _map(step['regions'], 'regionStep.regions');

  String text(
    Map<String, Object?> map,
    String group,
    String key, [
    List<String> placeholders = const [],
  ]) {
    final value = map[key];
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('$group.$key is missing or empty');
    }
    for (final placeholder in placeholders) {
      if (!value.contains('{$placeholder}')) {
        throw FormatException('$group.$key must contain {$placeholder}');
      }
    }
    return value;
  }

  return PayCopy(
    regionStep: RegionStepCopy(
      title: text(step, 'regionStep', 'title'),
      intro: text(step, 'regionStep', 'intro'),
      privacyNote: text(step, 'regionStep', 'privacyNote'),
      continueLabel: text(step, 'regionStep', 'continueLabel'),
      saveLabel: text(step, 'regionStep', 'saveLabel'),
      skipLabel: text(step, 'regionStep', 'skipLabel'),
      regionLabels: {
        for (final region in Region.values)
          region: text(regions, 'regionStep.regions', region.id),
      },
    ),
    pay: PayLinesCopy(
      typicalRange: text(pay, 'pay', 'typicalRange', ['low', 'high']),
      checkedLine: text(pay, 'pay', 'checkedLine', ['month', 'sources']),
      nationalFallbackNote: text(pay, 'pay', 'nationalFallbackNote'),
      disclaimer: text(pay, 'pay', 'disclaimer'),
      comingSoon: text(pay, 'pay', 'comingSoon'),
      regionLine: text(pay, 'pay', 'regionLine', ['region']),
      noRegion: text(pay, 'pay', 'noRegion'),
      changeRegion: text(pay, 'pay', 'changeRegion'),
    ),
  );
}

Map<String, Object?> _map(Object? json, String what) {
  if (json is Map<String, Object?>) return json;
  throw FormatException('$what must be an object');
}
