/// Reads and checks assets/roles/roles.json.
///
/// Every rule from docs/salary-data.md that can be checked by a computer is
/// checked here, so a bad edit fails a unit test in CI instead of showing a
/// wrong number to a tester.
library;

import 'dart:convert';

import 'region.dart';
import 'salary.dart';

/// The salary content file is broken. [message] names the role and field.
class SalaryFormatException implements Exception {
  const SalaryFormatException(this.message);

  final String message;

  @override
  String toString() => 'SalaryFormatException: $message';
}

/// Every role's pay, by role id, in file order.
class RoleSalaries {
  RoleSalaries({required this.version, required Map<String, RoleSalary> byId})
      : _byId = Map.unmodifiable(byId);

  final int version;
  final Map<String, RoleSalary> _byId;

  List<String> get roleIds => List.unmodifiable(_byId.keys);

  /// The pay for [roleId]. Throws for an unknown id: a role missing from
  /// the file is a content bug, not "no data".
  RoleSalary forRole(String roleId) =>
      _byId[roleId] ??
      (throw ArgumentError.value(roleId, 'roleId', 'No salary entry'));
}

/// The marker for a role whose pay hasn't been sourced yet.
const String notYetSourcedStatus = 'not_yet_sourced';

/// Amounts must be multiples of this, because ranges are rough.
const int roundingRand = 500;

/// Parses and validates [source], the text of roles.json.
RoleSalaries parseRoleSalaries(String source) {
  final Object? root;
  try {
    root = jsonDecode(source);
  } on FormatException catch (e) {
    throw SalaryFormatException('Not valid JSON: ${e.message}');
  }
  final file = _map(root, 'the file');

  final version = file['version'];
  if (version is! int) {
    throw const SalaryFormatException('version must be a whole number');
  }

  final byId = <String, RoleSalary>{};
  for (final entry in _list(file['roles'], 'roles')) {
    final role = _map(entry, 'each role');
    final id = role['id'];
    if (id is! String || id.isEmpty) {
      throw const SalaryFormatException('Every role needs an id');
    }
    if (byId.containsKey(id)) {
      throw SalaryFormatException('Duplicate role id "$id"');
    }
    // Explore roles never block validation (#151): one without pay data
    // shows "Pay range coming soon". Core roles must say so explicitly.
    final salary = role['salaryZar'];
    byId[id] = salary == null && role['tier'] == 'explore'
        ? const SalaryNotYetSourced()
        : _salary(id, salary);
  }
  return RoleSalaries(version: version, byId: byId);
}

RoleSalary _salary(String roleId, Object? json) {
  if (json == null) {
    throw SalaryFormatException(
      '$roleId: salaryZar is missing. Add a salary block, or '
      '{"status": "$notYetSourcedStatus"} if it is not sourced yet',
    );
  }
  final salary = _map(json, '$roleId: salaryZar');

  if (salary.containsKey('status')) {
    if (salary['status'] != notYetSourcedStatus) {
      throw SalaryFormatException(
        '$roleId: status must be "$notYetSourcedStatus"',
      );
    }
    return const SalaryNotYetSourced();
  }

  if (!salary.containsKey('national')) {
    throw SalaryFormatException('$roleId: national range is required');
  }
  final national = _range(salary['national'], '$roleId: national');

  final byRegion = <Region, SalaryRange>{};
  final regions = salary['byRegion'];
  if (regions != null) {
    _map(regions, '$roleId: byRegion').forEach((key, value) {
      final region = Region.fromId(key);
      if (region == null) {
        throw SalaryFormatException('$roleId: unknown region "$key"');
      }
      byRegion[region] = _range(value, '$roleId: byRegion.$key');
    });
  }

  final sources = [
    for (final source in _list(salary['sources'], '$roleId: sources'))
      _source(source, roleId),
  ];
  if (sources.length < 2) {
    throw SalaryFormatException('$roleId: needs at least 2 sources');
  }
  if (sources.map((s) => s.name).toSet().length < 2) {
    throw SalaryFormatException(
      '$roleId: sources must come from at least 2 different publishers',
    );
  }

  return SourcedSalary(
    national: national,
    byRegion: Map.unmodifiable(byRegion),
    sources: List.unmodifiable(sources),
    checked: _checked(salary['checked'], roleId),
  );
}

SalaryRange _range(Object? json, String where) {
  final values = _map(json, where)['entryMonthly'];
  if (values is! List || values.length != 2 || values.any((v) => v is! int)) {
    throw SalaryFormatException(
      '$where: entryMonthly must be [low, high] in whole rands',
    );
  }
  final low = values[0] as int;
  final high = values[1] as int;
  if (low <= 0) {
    throw SalaryFormatException('$where: amounts must be positive');
  }
  if (low >= high) {
    throw SalaryFormatException('$where: low must be below high');
  }
  if (low % roundingRand != 0 || high % roundingRand != 0) {
    throw SalaryFormatException(
      '$where: round low down and high up to the nearest R$roundingRand',
    );
  }
  return SalaryRange(low, high);
}

SalarySource _source(Object? json, String roleId) {
  final source = _map(json, '$roleId: each source');
  final name = source['name'];
  final url = source['url'];
  if (name is! String || name.isEmpty) {
    throw SalaryFormatException('$roleId: every source needs a name');
  }
  if (url is! String || !url.startsWith('https://')) {
    throw SalaryFormatException('$roleId: $name needs an https url');
  }
  return SalarySource(name: name, url: url);
}

final RegExp _yearMonth = RegExp(r'^(\d{4})-(0[1-9]|1[0-2])$');

YearMonth _checked(Object? json, String roleId) {
  final match = json is String ? _yearMonth.firstMatch(json) : null;
  if (match == null) {
    throw SalaryFormatException(
      '$roleId: checked must be the month checked, as YYYY-MM',
    );
  }
  return (year: int.parse(match[1]!), month: int.parse(match[2]!));
}

Map<String, Object?> _map(Object? json, String what) {
  if (json is Map<String, Object?>) return json;
  throw SalaryFormatException('$what must be an object');
}

List<Object?> _list(Object? json, String what) {
  if (json is List<Object?>) return json;
  throw SalaryFormatException('$what must be a list');
}
