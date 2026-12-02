import 'dart:convert';

import 'package:career_switch/features/matching/domain/also_worth_a_look.dart';
import 'package:career_switch/features/roles/domain/role_catalogue.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _core(String id) => {
      'id': id,
      'tier': 'core',
      'name': id,
      'family': 'f',
      'description': 'd',
    };

Map<String, Object?> _explore(String id, List<String> relatedCore) => {
      'id': id,
      'tier': 'explore',
      'name': id,
      'family': 'f',
      'description': 'd',
      'howToGetIn': 'h',
      'relatedCore': relatedCore,
    };

/// Core roles a–e, and explore roles in this file order.
final _catalogue = parseRoleCatalogue(
  jsonEncode({
    'version': 1,
    'families': [
      {'id': 'f', 'name': 'F'},
    ],
    'roles': [
      for (final id in ['a', 'b', 'c', 'd', 'e']) _core(id),
      _explore('x_c', ['c']),
      _explore('x_b', ['b']),
      _explore('x_a', ['a']),
      _explore('x_ab', ['a', 'b']),
      _explore('x_d', ['d']),
      _explore('x_a2', ['a']),
      _explore('x_e', ['e']),
    ],
  }),
);

List<String> _look(List<String> ranked, {int limit = 3}) => [
      for (final role in alsoWorthALook(_catalogue, ranked, limit: limit))
        role.id,
    ];

void main() {
  test('only explore roles related to the top 3 core matches count', () {
    // d and e are 4th and 5th, so x_d and x_e never show.
    expect(_look(['c', 'b', 'a', 'd', 'e'], limit: 10), [
      'x_c',
      'x_ab',
      'x_b',
      'x_a',
      'x_a2',
    ]);
  });

  test('returns at most 3 by default', () {
    expect(_look(['a', 'b', 'c']), hasLength(3));
  });

  test('a role related to a better match comes first', () {
    expect(_look(['c', 'b', 'a']), ['x_c', 'x_ab', 'x_b']);
  });

  test('a role related to two top matches beats one related to just one', () {
    // x_ab and x_a both touch a (1st), but x_ab also touches b (2nd).
    expect(_look(['a', 'b', 'c']), ['x_ab', 'x_a', 'x_a2']);
  });

  test('ties keep file order', () {
    expect(_look(['a', 'd', 'e']), ['x_a', 'x_ab', 'x_a2']);
  });

  test('fewer than 3 when fewer are related', () {
    expect(_look(['d', 'e', 'c']), ['x_d', 'x_e', 'x_c']);
    expect(_look(['e']), ['x_e']);
  });

  test('nothing for an empty ranking or an unknown id', () {
    expect(_look([]), isEmpty);
    expect(_look(['zzz']), isEmpty);
  });

  test('a limit of 0 gives nothing', () {
    expect(_look(['a', 'b', 'c'], limit: 0), isEmpty);
  });
}
