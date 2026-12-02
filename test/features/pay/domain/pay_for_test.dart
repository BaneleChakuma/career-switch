import 'package:career_switch/features/pay/domain/region.dart';
import 'package:career_switch/features/pay/domain/salary.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const national = SalaryRange(8000, 9000);
  const gauteng = SalaryRange(9000, 10500);
  const sources = [
    SalarySource(name: 'PayScale', url: 'https://www.payscale.com/a'),
    SalarySource(name: 'Indeed', url: 'https://za.indeed.com/b'),
  ];
  const salary = SourcedSalary(
    national: national,
    byRegion: {Region.gauteng: gauteng},
    sources: sources,
    checked: (year: 2026, month: 12),
  );

  group('Region', () {
    test('has the six options in the order they are shown', () {
      expect(Region.values.map((r) => r.id), [
        'gauteng',
        'western_cape',
        'kwazulu_natal',
        'other_sa',
        'remote',
        'not_sure',
      ]);
    });

    test('fromId reads ids and returns null for anything else', () {
      expect(Region.fromId('western_cape'), Region.westernCape);
      expect(Region.fromId('mars'), isNull);
      expect(Region.fromId(null), isNull);
    });
  });

  group('payFor', () {
    test('a region with sourced data gets its regional range', () {
      final pay = payFor(salary, Region.gauteng)!;
      expect(pay.range, gauteng);
      expect(pay.isRegional, isTrue);
      expect(pay.region, Region.gauteng);
      expect(pay.salary, same(salary));
    });

    test('a region without sourced data falls back to national', () {
      final pay = payFor(salary, Region.westernCape)!;
      expect(pay.range, national);
      expect(pay.isRegional, isFalse);
      expect(pay.region, Region.westernCape);
    });

    for (final region in [Region.remote, Region.notSure, null]) {
      test('${region?.id ?? 'skipped'} falls back to national', () {
        final pay = payFor(salary, region)!;
        expect(pay.range, national);
        expect(pay.isRegional, isFalse);
      });
    }

    test('a role not yet sourced has no pay, never a made-up number', () {
      expect(payFor(const SalaryNotYetSourced(), Region.gauteng), isNull);
      expect(payFor(const SalaryNotYetSourced(), null), isNull);
    });
  });
}
