import 'package:flutter/services.dart';

import '../../pay/data/pay_repository.dart';
import '../../pay/domain/salary_parser.dart';
import '../../roles/domain/role_catalogue.dart';
import '../domain/results_copy.dart';

/// Where the Top matches wording lives.
const String resultsCopyAssetPath = 'assets/results/results_copy.json';

/// What the Top matches screen needs besides the quiz and the region:
/// the role catalogue, pay and wording.
class ResultsContent {
  const ResultsContent({
    required this.catalogue,
    required this.salaries,
    required this.copy,
  });

  final RoleCatalogue catalogue;
  final RoleSalaries salaries;
  final ResultsCopy copy;
}

/// Loads and checks the bundled files. Throws if any of them is broken.
Future<ResultsContent> loadResultsContent(AssetBundle bundle) async {
  final roles = await bundle.loadString(roleSalariesAssetPath, cache: false);
  final copy = await bundle.loadString(resultsCopyAssetPath, cache: false);
  return ResultsContent(
    catalogue: parseRoleCatalogue(roles),
    salaries: parseRoleSalaries(roles),
    copy: parseResultsCopy(copy),
  );
}
