import 'dart:convert';

import 'package:career_switch/features/pay/domain/pay_copy.dart';
import 'package:career_switch/features/pay/domain/region.dart';
import 'package:career_switch/features/pay/domain/salary.dart';
import 'package:flutter_test/flutter_test.dart';

const _json = {
  'regionStep': {
    'title': 'Where?',
    'intro': 'Intro',
    'privacyNote': 'Stays on your phone',
    'continueLabel': 'See my matches',
    'saveLabel': 'Save',
    'skipLabel': 'Skip',
    'regions': {
      'gauteng': 'Gauteng',
      'western_cape': 'Western Cape',
      'kwazulu_natal': 'KwaZulu-Natal',
      'other_sa': 'Somewhere else in SA',
      'remote': 'Remote',
      'not_sure': 'Not sure',
    },
  },
  'pay': {
    'typicalRange': 'Typical starting pay: about {low}–{high} a month',
    'checkedLine': 'Checked {month} · {sources}',
    'nationalFallbackNote': 'National range.',
    'disclaimer': "Isn't a promise.",
    'comingSoon': 'Pay range coming soon',
    'regionLine': 'Pay for: {region}',
    'noRegion': 'Pay for: South Africa',
    'changeRegion': 'Change',
  },
};

PayCopy _copy([Map<String, Object?> json = _json]) =>
    parsePayCopy(jsonEncode(json));

void main() {
  group('formatRand', () {
    test('uses R and a comma between thousands', () {
      expect(formatRand(8000), 'R8,000');
      expect(formatRand(17500), 'R17,500');
      expect(formatRand(950), 'R950');
      expect(formatRand(1250000), 'R1,250,000');
    });
  });

  group('formatMonth', () {
    test('is a short month and the year', () {
      expect(formatMonth((year: 2026, month: 12)), 'Dec 2026');
      expect(formatMonth((year: 2027, month: 1)), 'Jan 2027');
    });
  });

  group('PayCopy', () {
    final copy = _copy();
    const salary = SourcedSalary(
      national: SalaryRange(8000, 9000),
      byRegion: {},
      sources: [
        SalarySource(name: 'PayScale', url: 'https://a'),
        SalarySource(name: 'PayScale', url: 'https://b'),
        SalarySource(name: 'Indeed', url: 'https://c'),
      ],
      checked: (year: 2026, month: 12),
    );

    test('reads a label for every region', () {
      for (final region in Region.values) {
        expect(copy.regionStep.regionLabel(region), isNotEmpty);
      }
      expect(
        copy.regionStep.regionLabel(Region.otherSa),
        'Somewhere else in SA',
      );
    });

    test('typical range wording', () {
      expect(
        copy.pay.typicalRange(const SalaryRange(8000, 9000)),
        'Typical starting pay: about R8,000–R9,000 a month',
      );
    });

    test('checked line names each publisher once, in file order', () {
      expect(
        copy.pay.checkedLine(salary),
        'Checked Dec 2026 · PayScale, Indeed',
      );
    });

    test('region line, or South Africa when skipped', () {
      expect(
        copy.pay.regionLine('Gauteng'),
        'Pay for: Gauteng',
      );
      expect(copy.pay.regionLine(null), 'Pay for: South Africa');
    });

    test('a missing region label fails, so no option shows blank', () {
      final json = jsonDecode(jsonEncode(_json)) as Map<String, Object?>;
      ((json['regionStep']! as Map)['regions'] as Map).remove('remote');
      expect(() => _copy(json), throwsA(isA<FormatException>()));
    });

    test('a missing string fails with its name', () {
      final json = jsonDecode(jsonEncode(_json)) as Map<String, Object?>;
      (json['pay']! as Map).remove('disclaimer');
      expect(
        () => _copy(json),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('pay.disclaimer'),
          ),
        ),
      );
    });

    test('a template without its placeholder fails', () {
      final json = jsonDecode(jsonEncode(_json)) as Map<String, Object?>;
      (json['pay']! as Map)['typicalRange'] = 'About {low} a month';
      expect(() => _copy(json), throwsA(isA<FormatException>()));
    });
  });
}
