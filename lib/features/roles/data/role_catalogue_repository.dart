import 'package:flutter/services.dart';

import '../../pay/data/pay_repository.dart' show roleSalariesAssetPath;
import '../domain/role_catalogue.dart';

/// Loads and checks the bundled role catalogue (the same file as the pay
/// data). Throws [RoleCatalogueFormatException] if it is broken.
Future<RoleCatalogue> loadRoleCatalogue(AssetBundle bundle) async =>
    parseRoleCatalogue(
      await bundle.loadString(roleSalariesAssetPath, cache: false),
    );
