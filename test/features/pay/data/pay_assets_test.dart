import 'dart:io';

import 'package:career_switch/features/pay/data/pay_repository.dart';
import 'package:career_switch/features/pay/domain/region.dart';
import 'package:career_switch/features/pay/domain/salary.dart';
import 'package:career_switch/features/pay/domain/salary_parser.dart';
import 'package:career_switch/features/quiz/data/quiz_repository.dart';
import 'package:career_switch/features/quiz/domain/quiz_parser.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Checks the real content files, so a bad edit fails CI instead of
/// showing a wrong number on a tester's phone.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('assets/roles/roles.json', () {
    late RoleSalaries salaries;
    setUpAll(() async => salaries = await loadRoleSalaries(rootBundle));

    test('every quiz role has a salary entry', () {
      final quiz = parseQuiz(File(quizAssetPath).readAsStringSync());
      expect(salaries.roleIds, containsAll(quiz.roles.map((r) => r.id)));
    });

    test('every sourced role has a national range (validated on load)', () {
      for (final id in salaries.roleIds) {
        final salary = salaries.forRole(id);
        if (salary is SourcedSalary) {
          expect(salary.national.low, lessThan(salary.national.high));
          expect(salary.sources.length, greaterThanOrEqualTo(2));
        }
      }
    });

    test('roles without 2 decent sources are marked, not guessed', () {
      // From the Dec 2026 research. When a refresh finds sources, update
      // this list on purpose (see docs/salary-data.md).
      // Explore roles (#151) aren't researched yet and don't count here.
      final quiz = parseQuiz(File(quizAssetPath).readAsStringSync());
      final notYet = [
        for (final role in quiz.roles)
          if (salaries.forRole(role.id) is SalaryNotYetSourced) role.id,
      ];
      expect(
        notYet,
        ['qa', 'ux', 'cyber', 'sysadmin', 'ba', 'devops', 'ai_trainer'],
      );
    });

    test('no regional ranges yet: none had 2 sources of 10+ salaries', () {
      for (final id in salaries.roleIds) {
        final salary = salaries.forRole(id);
        if (salary is SourcedSalary) {
          expect(salary.byRegion, isEmpty, reason: id);
        }
      }
    });
  });

  test('assets/pay/pay_copy.json loads, with a label for every region',
      () async {
    final copy = await loadPayCopy(rootBundle);
    expect(
      [for (final region in Region.values) copy.regionStep.regionLabel(region)],
      [
        'Gauteng',
        'Western Cape',
        'KwaZulu-Natal',
        'Somewhere else in SA',
        'Remote',
        'Not sure',
      ],
    );
    expect(
      copy.pay.typicalRange(const SalaryRange(8000, 9000)),
      'Typical starting pay: about R8,000–R9,000 a month',
    );
  });

  group('SharedPreferencesRegionStore', () {
    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    test('nothing saved reads as null', () async {
      expect(await SharedPreferencesRegionStore().read(), isNull);
    });

    test('saves the region id and reads it back', () async {
      await SharedPreferencesRegionStore().write(Region.kwazuluNatal);
      expect(
        await SharedPreferencesAsync().getString(
          SharedPreferencesRegionStore.key,
        ),
        'kwazulu_natal',
      );
      expect(await SharedPreferencesRegionStore().read(), Region.kwazuluNatal);
    });

    test('writing null forgets the saved region', () async {
      final store = SharedPreferencesRegionStore();
      await store.write(Region.gauteng);
      await store.write(null);
      expect(await store.read(), isNull);
    });

    test('an unknown stored id reads as null', () async {
      await SharedPreferencesAsync().setString(
        SharedPreferencesRegionStore.key,
        'atlantis',
      );
      expect(await SharedPreferencesRegionStore().read(), isNull);
    });
  });
}
