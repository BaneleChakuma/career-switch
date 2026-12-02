/// "Also worth a look": explore roles close to someone's best matches.
///
/// Pure Dart and a pure function, like the scorer. How it ranks is
/// explained in docs/matching.md.
library;

import '../../roles/domain/role_catalogue.dart';

/// How many of the top core matches explore roles are related to.
const int topMatchesConsidered = 3;

/// Up to [limit] explore roles whose `relatedCore` includes one of the
/// first 3 ids in [rankedCoreIds] (core role ids, best match first, as
/// `scoreMatches` returns them).
///
/// Order:
/// 1. related to a better match first (related to the 1st beats the 2nd);
/// 2. then related to more of the top 3;
/// 3. then the order in roles.json.
List<CatalogueRole> alsoWorthALook(
  RoleCatalogue catalogue,
  Iterable<String> rankedCoreIds, {
  int limit = 3,
}) {
  final top = rankedCoreIds.take(topMatchesConsidered).toList();

  final candidates =
      <(int bestPlace, int overlap, int fileIndex, CatalogueRole)>[
    for (final (index, role) in catalogue.exploreRoles.indexed)
      if (role.relatedCore.where(top.contains).toList() case final related
          when related.isNotEmpty)
        (
          related.map(top.indexOf).reduce((a, b) => a < b ? a : b),
          related.length,
          index,
          role,
        ),
  ];

  // Every key is compared explicitly, ending with file position, so the
  // result is the same every time even though List.sort isn't stable.
  candidates.sort((a, b) {
    if (a.$1 != b.$1) return a.$1.compareTo(b.$1);
    if (a.$2 != b.$2) return b.$2.compareTo(a.$2);
    return a.$3.compareTo(b.$3);
  });

  return [for (final c in candidates.take(limit)) c.$4];
}
