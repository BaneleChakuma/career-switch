import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/supabase_guard.dart';

/// The template every user table starts from must pass, unchanged.
final template = File('supabase/templates/user_table.sql').readAsStringSync();

/// A JWT-shaped string for [role], built at run time so this file never
/// holds one (the guard scans every tracked file, this one included).
String jwt(String role) {
  String part(Object json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  return '${part({'alg': 'HS256'})}.'
      '${part({'iss': 'supabase', 'role': role})}.sig';
}

List<String> rules(String sql) =>
    [for (final p in checkMigration(sql)) p.split(':').first];

void main() {
  test('the user-table template passes', () {
    expect(checkMigration(template), isEmpty);
  });

  test('the real migrations pass', () {
    for (final file in Directory('supabase/migrations').listSync()) {
      if (file is! File || !file.path.endsWith('.sql')) continue;
      expect(
        checkMigration(file.readAsStringSync()),
        isEmpty,
        reason: file.path,
      );
    }
  });

  group('CI fails a migration that', () {
    test('creates a table without RLS', () {
      expect(
        rules(
          template.replaceAll(
            'alter table public.things enable row level security;',
            '',
          ),
        ),
        contains('rls-missing'),
      );
    });

    test('creates an unqualified table without RLS', () {
      expect(
        rules('create table notes (id int);'),
        containsAll(['rls-missing', 'no-policy']),
      );
    });

    test('disables RLS', () {
      expect(
        rules('alter table public.things disable row level security;'),
        contains('rls-disabled'),
      );
    });

    test('uses "using (true)"', () {
      expect(
        rules(
          template.replaceFirst(
            'using ((select auth.uid()) = user_id);',
            'using (true);',
          ),
        ),
        contains('using-true'),
      );
      expect(rules('with check ( true )'), contains('using-true'));
    });

    test('writes one policy for all operations', () {
      expect(
        rules('create policy "x" on public.things for all to authenticated '
            'using ((select auth.uid()) = user_id);'),
        contains('for-all'),
      );
    });

    test('calls auth.uid() without (select …)', () {
      expect(
        rules(
          'create policy "x" on t for select using (auth.uid() = user_id);',
        ),
        contains('uid-not-wrapped'),
      );
    });

    test('uses auth.role(), user_metadata or SECURITY DEFINER', () {
      expect(
        rules("using (auth.role() = 'authenticated')"),
        contains('auth-role'),
      );
      expect(
        rules("using ((auth.jwt() -> 'user_metadata' ->> 'admin') = 'true')"),
        contains('user-metadata'),
      );
      expect(
        rules('create function f() returns void language sql '
            'security definer as \$\$ select 1 \$\$;'),
        contains('security-definer'),
      );
    });

    test('grants a table to anon', () {
      expect(
        rules('grant select on table public.things to anon, authenticated;'),
        contains('anon-grant'),
      );
    });
  });

  test('a commented, reasoned exception is allowed; a bare one is not', () {
    const sql = 'create policy "Anyone reads roles" on public.roles '
        'for select to anon using (true);';
    expect(rules(sql), contains('using-true'));
    expect(
      rules('-- guard: allow using-true: role names are public data\n$sql'),
      isNot(contains('using-true')),
    );
    expect(
      rules('-- guard: allow using-true:\n$sql'),
      contains('using-true'),
      reason: 'an exception needs a reason',
    );
  });

  test('tables in other schemas are not checked here', () {
    expect(rules('create table private.rate_limits (ip inet);'), isEmpty);
  });

  group('secret keys', () {
    test('a secret key or service_role JWT is found', () {
      expect(containsSecretKey('key = sb_secret_${'a' * 30}'), isTrue);
      expect(jwt('service_role'), startsWith('eyJ'));
      // A JWT whose payload is {"role":"service_role", ...}.
      expect(
        containsSecretKey(jwt('service_role')),
        isTrue,
      );
    });

    test('publishable keys, anon JWTs and short examples are fine', () {
      expect(containsSecretKey('sb_publishable_abc123'), isFalse);
      expect(containsSecretKey("startsWith('sb_secret_')"), isFalse);
      expect(
        containsSecretKey(jwt('anon')),
        isFalse,
      );
    });
  });
}
