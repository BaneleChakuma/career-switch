import 'dart:convert';

import 'package:career_switch/features/roles/domain/role_catalogue.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _core(String id, {String family = 'software'}) => {
      'id': id,
      'tier': 'core',
      'name': 'Role $id',
      'family': family,
      'description': 'What $id does.',
      'salaryZar': {'status': 'not_yet_sourced'},
    };

Map<String, Object?> _explore(
  String id, {
  List<Object?> relatedCore = const ['dev'],
  String family = 'software',
}) =>
    {
      'id': id,
      'tier': 'explore',
      'name': 'Role $id',
      'family': family,
      'description': 'What $id does.',
      'howToGetIn': 'How to get into $id.',
      'relatedCore': relatedCore,
    };

Map<String, Object?> _file({
  List<Map<String, Object?>>? roles,
  List<Object?>? families,
  List<Object?>? notes,
}) =>
    {
      'version': 2,
      'families': families ??
          [
            {'id': 'software', 'name': 'Software'},
            {'id': 'data', 'name': 'Data'},
          ],
      'everyRoleNotes': notes ??
          [
            {'id': 'translation', 'text': 'Languages help in any role.'},
          ],
      'roles': roles ?? [_core('dev'), _core('data'), _explore('frontend')],
    };

RoleCatalogue _parse(Map<String, Object?> json) =>
    parseRoleCatalogue(jsonEncode(json));

void _expectInvalid(Map<String, Object?> json, String mentions) {
  expect(
    () => _parse(json),
    throwsA(
      isA<RoleCatalogueFormatException>().having(
        (e) => e.message,
        'message',
        contains(mentions),
      ),
    ),
  );
}

void main() {
  group('parsing', () {
    test('reads families, roles by tier and the every-role notes', () {
      final catalogue = _parse(_file());

      expect(catalogue.version, 2);
      expect(catalogue.families.map((f) => f.name), ['Software', 'Data']);
      expect(catalogue.coreRoles.map((r) => r.id), ['dev', 'data']);
      expect(catalogue.exploreRoles.map((r) => r.id), ['frontend']);

      final frontend = catalogue.byId('frontend');
      expect(frontend.tier, RoleTier.explore);
      expect(frontend.name, 'Role frontend');
      expect(frontend.description, 'What frontend does.');
      expect(frontend.howToGetIn, 'How to get into frontend.');
      expect(frontend.relatedCore, ['dev']);
      expect(catalogue.familyOf(frontend).name, 'Software');

      expect(catalogue.everyRoleNotes.single.id, 'translation');
      expect(
        catalogue.everyRoleNotes.single.text,
        'Languages help in any role.',
      );
    });

    test('a core role has no relatedCore and may skip howToGetIn', () {
      final dev = _parse(_file()).byId('dev');
      expect(dev.tier, RoleTier.core);
      expect(dev.relatedCore, isEmpty);
      expect(dev.howToGetIn, isNull);
    });

    test('the every-role notes are optional', () {
      final json = _file()..remove('everyRoleNotes');
      expect(_parse(json).everyRoleNotes, isEmpty);
    });

    test('byId throws for an unknown id', () {
      expect(() => _parse(_file()).byId('nope'), throwsArgumentError);
    });

    test('the lists cannot be changed from outside', () {
      final catalogue = _parse(_file());
      expect(() => catalogue.roles.clear(), throwsUnsupportedError);
      expect(
        () => catalogue.byId('frontend').relatedCore.clear(),
        throwsUnsupportedError,
      );
    });
  });

  group('validation', () {
    test('rejects text that is not JSON', () {
      expect(
        () => parseRoleCatalogue('{nope'),
        throwsA(isA<RoleCatalogueFormatException>()),
      );
    });

    test('needs a whole-number version', () {
      _expectInvalid(_file()..['version'] = '2', 'version');
    });

    test('rejects a duplicate family id', () {
      _expectInvalid(
        _file(
          families: [
            {'id': 'software', 'name': 'Software'},
            {'id': 'software', 'name': 'Again'},
          ],
        ),
        'Duplicate family id "software"',
      );
    });

    test('rejects a duplicate role id', () {
      _expectInvalid(
        _file(roles: [_core('dev'), _core('dev')]),
        'Duplicate role id "dev"',
      );
    });

    test('rejects an unknown tier', () {
      _expectInvalid(
        _file(roles: [_core('dev')..['tier'] = 'bonus']),
        'dev: tier must be "core" or "explore"',
      );
    });

    test('rejects an unknown family', () {
      _expectInvalid(
        _file(roles: [_core('dev', family: 'nope')]),
        'dev: unknown family "nope"',
      );
    });

    for (final field in ['name', 'description']) {
      test('every role needs a $field', () {
        _expectInvalid(
          _file(roles: [_core('dev')..remove(field)]),
          'dev: "$field" must be non-empty text',
        );
      });
    }

    test('an explore role needs a howToGetIn line', () {
      _expectInvalid(
        _file(
          roles: [
            _core('dev'),
            _explore('frontend')..remove('howToGetIn'),
          ],
        ),
        'frontend: "howToGetIn" must be non-empty text',
      );
    });

    test('an explore role needs 1 or 2 related core roles', () {
      _expectInvalid(
        _file(roles: [_core('dev'), _explore('frontend', relatedCore: [])]),
        'frontend: relatedCore must list 1 or 2 core role ids',
      );
      _expectInvalid(
        _file(
          roles: [
            _core('dev'),
            _core('data'),
            _core('ux'),
            _explore('frontend', relatedCore: ['dev', 'data', 'ux']),
          ],
        ),
        'frontend: relatedCore must list 1 or 2 core role ids',
      );
    });

    test('relatedCore must name core roles, once each', () {
      _expectInvalid(
        _file(
          roles: [
            _core('dev'),
            _explore('frontend', relatedCore: ['x']),
          ],
        ),
        'frontend: relatedCore "x" is not a core role',
      );
      _expectInvalid(
        _file(
          roles: [
            _core('dev'),
            _explore('mobile'),
            _explore('frontend', relatedCore: ['mobile']),
          ],
        ),
        'frontend: relatedCore "mobile" is not a core role',
      );
      _expectInvalid(
        _file(
          roles: [
            _core('dev'),
            _explore('frontend', relatedCore: ['dev', 'dev']),
          ],
        ),
        'frontend: relatedCore lists "dev" twice',
      );
    });

    test('a core role cannot have relatedCore', () {
      _expectInvalid(
        _file(roles: [_core('dev')..['relatedCore'] = <String>[]]),
        'dev: only explore roles have relatedCore',
      );
    });

    test('rejects a note without text', () {
      _expectInvalid(
        _file(
          notes: [
            {'id': 'translation'},
          ],
        ),
        'translation: "text" must be non-empty text',
      );
    });
  });
}
