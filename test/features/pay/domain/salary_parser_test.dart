import 'dart:convert';

import 'package:career_switch/features/pay/domain/region.dart';
import 'package:career_switch/features/pay/domain/salary.dart';
import 'package:career_switch/features/pay/domain/salary_parser.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _sourced({
  List<int> national = const [8000, 9000],
  Map<String, Object?> byRegion = const {},
  List<Object?>? sources,
  String checked = '2026-12',
}) =>
    {
      'national': {'entryMonthly': national},
      'byRegion': byRegion,
      'sources': sources ??
          [
            {'name': 'PayScale', 'url': 'https://www.payscale.com/a'},
            {'name': 'Indeed', 'url': 'https://za.indeed.com/b'},
          ],
      'checked': checked,
    };

Map<String, Object?> _file(List<Map<String, Object?>> roles) =>
    {'version': 1, 'roles': roles};

RoleSalaries _parse(Map<String, Object?> json) =>
    parseRoleSalaries(jsonEncode(json));

void _expectInvalid(Map<String, Object?> json, String mentions) {
  expect(
    () => _parse(json),
    throwsA(
      isA<SalaryFormatException>().having(
        (e) => e.message,
        'message',
        contains(mentions),
      ),
    ),
  );
}

void main() {
  group('parsing', () {
    test('reads a sourced role', () {
      final salaries = _parse(
        _file([
          {
            'id': 'support',
            'salaryZar': _sourced(
              byRegion: {
                'gauteng': {
                  'entryMonthly': [9000, 10500],
                },
              },
            ),
          },
        ]),
      );

      final support = salaries.forRole('support') as SourcedSalary;
      expect(support.national, const SalaryRange(8000, 9000));
      expect(
        support.byRegion,
        {Region.gauteng: const SalaryRange(9000, 10500)},
      );
      expect(support.sources.map((s) => s.name), ['PayScale', 'Indeed']);
      expect(support.sources.first.url, 'https://www.payscale.com/a');
      expect(support.checked, (year: 2026, month: 12));
    });

    test('reads a role marked not yet sourced', () {
      final salaries = _parse(
        _file([
          {
            'id': 'qa',
            'salaryZar': {'status': 'not_yet_sourced'},
          },
        ]),
      );
      expect(salaries.forRole('qa'), isA<SalaryNotYetSourced>());
    });

    test('byRegion is optional', () {
      final json = _sourced()..remove('byRegion');
      final salaries = _parse(
        _file([
          {'id': 'dev', 'salaryZar': json},
        ]),
      );
      expect((salaries.forRole('dev') as SourcedSalary).byRegion, isEmpty);
    });

    test('keeps the role ids in file order', () {
      final salaries = _parse(
        _file([
          {
            'id': 'qa',
            'salaryZar': {'status': 'not_yet_sourced'},
          },
          {'id': 'dev', 'salaryZar': _sourced()},
        ]),
      );
      expect(salaries.roleIds, ['qa', 'dev']);
    });

    test('an unknown role is an error, not a silent null', () {
      final salaries = _parse(_file([]));
      expect(() => salaries.forRole('pilot'), throwsArgumentError);
    });

    test('broken JSON fails with a clear error', () {
      expect(
        () => parseRoleSalaries('{"version": 1,'),
        throwsA(isA<SalaryFormatException>()),
      );
    });
  });

  group('validation: a role cannot be forgotten', () {
    test('a missing salaryZar fails', () {
      _expectInvalid(
        _file([
          {'id': 'qa'},
        ]),
        'qa: salaryZar',
      );
      _expectInvalid(
        _file([
          {'id': 'qa', 'tier': 'core'},
        ]),
        'qa: salaryZar',
      );
    });

    test('an explore role without salaryZar is not yet sourced (#151)', () {
      final salaries = _parse(
        _file([
          {'id': 'gis', 'tier': 'explore'},
        ]),
      );
      expect(salaries.forRole('gis'), isA<SalaryNotYetSourced>());
    });

    test('an unknown status fails', () {
      _expectInvalid(
        _file([
          {
            'id': 'qa',
            'salaryZar': {'status': 'todo'},
          },
        ]),
        'status',
      );
    });

    test('role ids are unique', () {
      _expectInvalid(
        _file([
          {'id': 'dev', 'salaryZar': _sourced()},
          {'id': 'dev', 'salaryZar': _sourced()},
        ]),
        'Duplicate role id "dev"',
      );
    });
  });

  group('validation: ranges', () {
    void expectBadRange(List<int> range, String mentions) => _expectInvalid(
          _file([
            {'id': 'dev', 'salaryZar': _sourced(national: range)},
          ]),
          mentions,
        );

    test('the national range is required', () {
      _expectInvalid(
        _file([
          {'id': 'dev', 'salaryZar': _sourced()..remove('national')},
        ]),
        'dev: national',
      );
    });

    test('a range is exactly [low, high]', () {
      expectBadRange([8000], 'entryMonthly');
      expectBadRange([8000, 9000, 10000], 'entryMonthly');
    });

    test('low must be below high', () {
      expectBadRange([9000, 9000], 'low');
      expectBadRange([9500, 9000], 'low');
    });

    test('amounts are positive', () {
      expectBadRange([0, 9000], 'positive');
    });

    test('amounts are rounded to R500, because ranges are rough', () {
      expectBadRange([8149, 9000], '500');
    });

    test('regional ranges follow the same rules', () {
      _expectInvalid(
        _file([
          {
            'id': 'dev',
            'salaryZar': _sourced(
              byRegion: {
                'gauteng': {
                  'entryMonthly': [10000, 9000],
                },
              },
            ),
          },
        ]),
        'gauteng',
      );
    });

    test('regions must be known region ids', () {
      _expectInvalid(
        _file([
          {
            'id': 'dev',
            'salaryZar': _sourced(
              byRegion: {
                'joburg': {
                  'entryMonthly': [9000, 10000],
                },
              },
            ),
          },
        ]),
        'joburg',
      );
    });
  });

  group('validation: sources and date', () {
    test('at least 2 sources', () {
      _expectInvalid(
        _file([
          {
            'id': 'dev',
            'salaryZar': _sourced(
              sources: [
                {'name': 'PayScale', 'url': 'https://www.payscale.com/a'},
              ],
            ),
          },
        ]),
        'at least 2',
      );
    });

    test('from at least 2 different publishers', () {
      _expectInvalid(
        _file([
          {
            'id': 'dev',
            'salaryZar': _sourced(
              sources: [
                {'name': 'PayScale', 'url': 'https://www.payscale.com/a'},
                {'name': 'PayScale', 'url': 'https://www.payscale.com/b'},
              ],
            ),
          },
        ]),
        'different publishers',
      );
    });

    test('each source has a name and an https url', () {
      _expectInvalid(
        _file([
          {
            'id': 'dev',
            'salaryZar': _sourced(
              sources: [
                {'name': 'PayScale', 'url': 'http://www.payscale.com/a'},
                {'name': 'Indeed', 'url': 'https://za.indeed.com/b'},
              ],
            ),
          },
        ]),
        'https',
      );
      _expectInvalid(
        _file([
          {
            'id': 'dev',
            'salaryZar': _sourced(
              sources: [
                {'url': 'https://www.payscale.com/a'},
                {'name': 'Indeed', 'url': 'https://za.indeed.com/b'},
              ],
            ),
          },
        ]),
        'name',
      );
    });

    test('checked is YYYY-MM', () {
      for (final bad in ['2026-13', '2026-1', 'Dec 2026', '2026-12-02']) {
        _expectInvalid(
          _file([
            {'id': 'dev', 'salaryZar': _sourced(checked: bad)},
          ]),
          'checked',
        );
      }
    });
  });
}
