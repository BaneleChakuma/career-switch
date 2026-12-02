import 'dart:io';

import 'package:career_switch/features/matching/data/results_repository.dart';
import 'package:career_switch/features/matching/domain/results_copy.dart';
import 'package:career_switch/features/pay/data/pay_repository.dart';
import 'package:career_switch/features/pay/domain/salary_parser.dart';
import 'package:career_switch/features/roles/domain/role_catalogue.dart';

/// The real Top matches content (roles, pay, wording), read straight from
/// disk. Like `realPayCopy`, this works inside a widget test's fake clock,
/// where loading an asset doesn't.
ResultsContent realResultsContent() {
  final roles = File(roleSalariesAssetPath).readAsStringSync();
  return ResultsContent(
    catalogue: parseRoleCatalogue(roles),
    salaries: parseRoleSalaries(roles),
    copy: parseResultsCopy(File(resultsCopyAssetPath).readAsStringSync()),
  );
}
