/// Every tech role the app knows about, as stored in
/// assets/roles/roles.json: the core roles the quiz scores, and the
/// explore roles shown as "Also worth a look" and as role pages.
///
/// Pure Dart (no Flutter imports), so it is unit tested on its own and
/// reused by the web app. Pay lives in the same file but is read by
/// `salary_parser.dart`, so each parser checks one concern.
library;

import 'dart:convert';

/// Which part of the app a role belongs to.
enum RoleTier {
  /// Scored by the quiz. Every core role is also a quiz role.
  core,

  /// Not in the quiz, to keep it short. Shown next to related core
  /// matches and as its own role page.
  explore,
}

/// A group of related roles, such as "Data" or "Security".
class RoleFamily {
  const RoleFamily({required this.id, required this.name});

  final String id;
  final String name;
}

/// One role in the catalogue.
class CatalogueRole {
  CatalogueRole({
    required this.id,
    required this.tier,
    required this.name,
    required this.familyId,
    required this.description,
    required List<String> relatedCore,
    this.howToGetIn,
  }) : relatedCore = List.unmodifiable(relatedCore);

  final String id;
  final RoleTier tier;
  final String name;
  final String familyId;

  /// What the job is, in plain language.
  final String description;

  /// One line on how people usually get in. Always set for explore roles.
  final String? howToGetIn;

  /// For explore roles: the 1 or 2 core role ids it's closest to. Empty for
  /// core roles.
  final List<String> relatedCore;
}

/// A note shown on every role page, such as the translation route: a way
/// into any role, not a role of its own.
class RoleNote {
  const RoleNote({required this.id, required this.text});

  final String id;
  final String text;
}

class RoleCatalogue {
  RoleCatalogue({
    required this.version,
    required List<RoleFamily> families,
    required List<CatalogueRole> roles,
    required List<RoleNote> everyRoleNotes,
  })  : families = List.unmodifiable(families),
        roles = List.unmodifiable(roles),
        everyRoleNotes = List.unmodifiable(everyRoleNotes);

  final int version;
  final List<RoleFamily> families;

  /// Every role, in file order.
  final List<CatalogueRole> roles;
  final List<RoleNote> everyRoleNotes;

  List<CatalogueRole> get coreRoles => [
        for (final role in roles)
          if (role.tier == RoleTier.core) role,
      ];

  List<CatalogueRole> get exploreRoles => [
        for (final role in roles)
          if (role.tier == RoleTier.explore) role,
      ];

  /// The role with [id]. Throws for an unknown id: asking for a role that
  /// isn't in the file is a bug, not "no data".
  CatalogueRole byId(String id) {
    for (final role in roles) {
      if (role.id == id) return role;
    }
    throw ArgumentError.value(id, 'id', 'No such role');
  }

  /// The family of [role]. The parser guarantees it exists.
  RoleFamily familyOf(CatalogueRole role) =>
      families.firstWhere((f) => f.id == role.familyId);
}

/// The role file is broken. [message] names the role and field.
class RoleCatalogueFormatException implements Exception {
  const RoleCatalogueFormatException(this.message);

  final String message;

  @override
  String toString() => 'RoleCatalogueFormatException: $message';
}

/// Parses and checks [source], the text of roles.json.
///
/// Rules (also in docs/matching.md):
/// - family and role ids are unique, and every role's family exists
/// - tier is core or explore; every role has a name and a description
/// - an explore role has a howToGetIn line and 1 or 2 relatedCore ids,
///   each a core role, listed once; a core role has no relatedCore
/// - every-role notes, if present, each have an id and text
RoleCatalogue parseRoleCatalogue(String source) {
  final Object? json;
  try {
    json = jsonDecode(source);
  } on FormatException catch (e) {
    throw RoleCatalogueFormatException('Not valid JSON: ${e.message}');
  }
  final file = _map(json, 'the file');

  final version = file['version'];
  if (version is! int) {
    throw const RoleCatalogueFormatException(
      'version must be a whole number',
    );
  }

  final families = <RoleFamily>[];
  for (final item in _list(file['families'], 'families')) {
    final map = _map(item, 'each family');
    final id = _text(map, 'id', 'a family');
    if (families.any((f) => f.id == id)) {
      throw RoleCatalogueFormatException('Duplicate family id "$id"');
    }
    families.add(RoleFamily(id: id, name: _text(map, 'name', id)));
  }

  // First pass: ids and tiers, so relatedCore can be checked against the
  // core roles wherever they sit in the file.
  final roleMaps = [
    for (final item in _list(file['roles'], 'roles')) _map(item, 'each role'),
  ];
  final tiers = <String, RoleTier>{};
  for (final map in roleMaps) {
    final id = _text(map, 'id', 'a role');
    if (tiers.containsKey(id)) {
      throw RoleCatalogueFormatException('Duplicate role id "$id"');
    }
    final tier = RoleTier.values.asNameMap()[map['tier']];
    if (tier == null) {
      throw RoleCatalogueFormatException(
        '$id: tier must be "core" or "explore"',
      );
    }
    tiers[id] = tier;
  }

  CatalogueRole parseRole(Map<String, Object?> map) {
    final id = map['id']! as String;
    final tier = tiers[id]!;

    final family = _text(map, 'family', id);
    if (!families.any((f) => f.id == family)) {
      throw RoleCatalogueFormatException('$id: unknown family "$family"');
    }

    final related = <String>[];
    if (tier == RoleTier.core) {
      if (map.containsKey('relatedCore')) {
        throw RoleCatalogueFormatException(
          '$id: only explore roles have relatedCore',
        );
      }
    } else {
      final list = map['relatedCore'];
      if (list is! List<Object?> || list.isEmpty || list.length > 2) {
        throw RoleCatalogueFormatException(
          '$id: relatedCore must list 1 or 2 core role ids',
        );
      }
      for (final other in list) {
        if (other is! String || tiers[other] != RoleTier.core) {
          throw RoleCatalogueFormatException(
            '$id: relatedCore "$other" is not a core role',
          );
        }
        if (related.contains(other)) {
          throw RoleCatalogueFormatException(
            '$id: relatedCore lists "$other" twice',
          );
        }
        related.add(other);
      }
    }

    return CatalogueRole(
      id: id,
      tier: tier,
      name: _text(map, 'name', id),
      familyId: family,
      description: _text(map, 'description', id),
      howToGetIn: tier == RoleTier.explore
          ? _text(map, 'howToGetIn', id)
          : _optionalText(map, 'howToGetIn', id),
      relatedCore: related,
    );
  }

  final notes = <RoleNote>[];
  final rawNotes = file['everyRoleNotes'];
  if (rawNotes != null) {
    for (final item in _list(rawNotes, 'everyRoleNotes')) {
      final map = _map(item, 'each note');
      final id = _text(map, 'id', 'a note');
      notes.add(RoleNote(id: id, text: _text(map, 'text', id)));
    }
  }

  return RoleCatalogue(
    version: version,
    families: families,
    roles: [for (final map in roleMaps) parseRole(map)],
    everyRoleNotes: notes,
  );
}

Map<String, Object?> _map(Object? json, String what) {
  if (json is Map<String, Object?>) return json;
  throw RoleCatalogueFormatException('$what must be an object');
}

List<Object?> _list(Object? json, String what) {
  if (json is List<Object?> && json.isNotEmpty) return json;
  throw RoleCatalogueFormatException('$what must be a non-empty list');
}

String _text(Map<String, Object?> map, String key, String where) {
  final value = map[key];
  if (value is String && value.trim().isNotEmpty) return value;
  throw RoleCatalogueFormatException('$where: "$key" must be non-empty text');
}

String? _optionalText(Map<String, Object?> map, String key, String where) =>
    map.containsKey(key) ? _text(map, key, where) : null;
