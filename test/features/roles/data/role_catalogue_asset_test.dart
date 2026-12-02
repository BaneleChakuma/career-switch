import 'dart:io';

import 'package:career_switch/features/matching/domain/also_worth_a_look.dart';
import 'package:career_switch/features/pay/data/pay_repository.dart';
import 'package:career_switch/features/pay/domain/salary.dart';
import 'package:career_switch/features/quiz/data/quiz_repository.dart';
import 'package:career_switch/features/quiz/domain/quiz_parser.dart';
import 'package:career_switch/features/roles/data/role_catalogue_repository.dart';
import 'package:career_switch/features/roles/domain/role_catalogue.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Checks the real assets/roles/roles.json, so a bad edit fails CI.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late RoleCatalogue catalogue;
  setUpAll(() async => catalogue = await loadRoleCatalogue(rootBundle));

  final quiz = parseQuiz(File(quizAssetPath).readAsStringSync());

  test('the core roles are exactly the quiz roles, with the same names', () {
    expect(
      catalogue.coreRoles.map((r) => (r.id, r.name)),
      quiz.roles.map((r) => (r.id, r.name)),
    );
  });

  test('all 18 explore roles from #151 are there', () {
    expect(catalogue.exploreRoles.map((r) => r.name), [
      'Front-end / Web Developer',
      'Mobile App Developer',
      'Junior Data Engineer',
      'Junior Database Administrator',
      'GIS / Mapping Analyst',
      'BI / Reporting Analyst',
      'Digital Marketing / SEO',
      'Community Manager / DevRel',
      'Product Owner (associate)',
      'Customer Success',
      'Network Engineer',
      'SOC Analyst',
      'GRC / Privacy Compliance',
      'UI / Visual Designer',
      'Content Designer / UX Writer',
      'Low-code / RPA Admin',
      'Technical Writer',
      'Scrum Master / Project Coordinator',
    ]);
  });

  test('every core match has something "also worth a look"', () {
    for (final core in catalogue.coreRoles) {
      expect(
        alsoWorthALook(catalogue, [core.id]),
        isNotEmpty,
        reason: core.name,
      );
    }
  });

  test('the worked example in docs/matching.md holds', () {
    expect(
      alsoWorthALook(catalogue, ['dev', 'ux', 'data']).map((r) => r.id),
      ['frontend', 'data_engineer', 'mobile'],
    );
  });

  test('every family is used', () {
    for (final family in catalogue.families) {
      expect(
        catalogue.roles.where((r) => r.familyId == family.id),
        isNotEmpty,
        reason: family.name,
      );
    }
  });

  test('translation is a note on every role page, not a role', () {
    expect(
      catalogue.everyRoleNotes.map((n) => n.id),
      contains('translation'),
    );
    expect(
      catalogue.roles.map((r) => r.name.toLowerCase()),
      everyElement(isNot(contains('translat'))),
    );
  });

  test('every explore role loads with pay, sourced or not', () async {
    final salaries = await loadRoleSalaries(rootBundle);
    for (final role in catalogue.exploreRoles) {
      expect(salaries.forRole(role.id), isA<RoleSalary>(), reason: role.id);
    }
  });
}
