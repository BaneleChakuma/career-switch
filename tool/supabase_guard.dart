// Database guardrails (#128), run in CI:
//
//   dart run tool/supabase_guard.dart
//
// 1. Every migration in supabase/migrations/ follows docs/SECURITY.md: a
//    new public table turns on RLS in the same file and has its own
//    per-operation policies using (select auth.uid()); no "using (true)",
//    no "disable row level security", no SECURITY DEFINER, no grants to
//    anon, no auth.role() and no user_metadata.
// 2. No Supabase secret key (sb_secret_… or a service_role JWT) appears
//    anywhere in the repository.
//
// A migration can make a deliberate exception with a comment that names
// the rule and gives a reason, for example:
//   -- guard: allow using-true: role names are public reference data
// Reviewers should question every such line.
import 'dart:io';

/// The rules a migration can be exempted from, by comment.
const Set<String> exemptableRules = {
  'using-true',
  'security-definer',
  'anon-grant',
  'no-policy',
};

/// Problems in one migration file, each starting with its rule id.
List<String> checkMigration(String sql) {
  final allowed = {
    for (final m in RegExp(
      r'--[ \t]*guard:[ \t]*allow[ \t]+([a-z-]+)[ \t]*:[ \t]*\S',
      caseSensitive: false,
    ).allMatches(sql))
      m.group(1)!.toLowerCase(),
  };
  // Comments removed, lower case, all whitespace as single spaces.
  final code = sql
      .replaceAll(RegExp(r'--[^\n]*'), '')
      .replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '')
      .toLowerCase()
      .replaceAll(RegExp(r'\s+'), ' ');

  final problems = <String>[];
  void problem(String rule, String message) {
    if (!allowed.contains(rule)) problems.add('$rule: $message');
  }

  final tables = [
    for (final m in RegExp(
      r'create (?:unlogged )?table (?:if not exists )?((?:"?\w+"?\.)?"?\w+"?)',
    ).allMatches(code))
      m.group(1)!.replaceAll('"', ''),
  ];
  for (final qualified in tables) {
    final parts = qualified.split('.');
    if (parts.length == 2 && parts.first != 'public') continue;
    final name = parts.last;
    final ref = '(?:public\\.)?"?$name"?';
    if (!RegExp('alter table (?:only )?$ref enable row level security')
        .hasMatch(code)) {
      problem(
        'rls-missing',
        'table "$name" must enable row level security in the same migration',
      );
    }
    if (!RegExp('create policy "[^"]*" on $ref ').hasMatch(code) &&
        !RegExp('create policy \\w+ on $ref ').hasMatch(code)) {
      problem('no-policy', 'table "$name" has no policies in this migration');
    }
  }

  if (code.contains('disable row level security')) {
    problem('rls-disabled', 'never disable row level security');
  }
  if (RegExp(r'(using|with check) \( ?true ?\)').hasMatch(code)) {
    problem(
      'using-true',
      '"using (true)" lets anyone see every row; check ownership instead',
    );
  }
  if (RegExp(r'\bfor all\b').hasMatch(code)) {
    problem(
      'for-all',
      'write one policy per operation (select, insert, update, delete), '
          'not "for all"',
    );
  }
  for (final m in RegExp(r'auth\.uid\(\)').allMatches(code)) {
    final before = code.substring(0, m.start);
    // A column default runs once per insert, so it needn't be wrapped.
    if (before.endsWith('default ')) continue;
    if (!RegExp(r'\( ?select $').hasMatch(before)) {
      problem(
        'uid-not-wrapped',
        'write "(select auth.uid())", so Postgres runs it once per query',
      );
      break;
    }
  }
  if (code.contains('auth.role()')) {
    problem('auth-role', 'auth.role() is deprecated: use "to authenticated"');
  }
  if (code.contains('user_metadata')) {
    problem(
      'user-metadata',
      'user_metadata can be edited by the user: never use it for access',
    );
  }
  if (code.contains('security definer')) {
    problem(
      'security-definer',
      'SECURITY DEFINER bypasses RLS: use SECURITY INVOKER',
    );
  }
  if (RegExp(r'\bgrant [^;]* to [^;]*\banon\b').hasMatch(code)) {
    problem(
      'anon-grant',
      'signed-out users keep everything on the phone: grant to '
          'authenticated only',
    );
  }
  return problems;
}

final RegExp _secretKey = RegExp(r'sb_secret_[A-Za-z0-9_-]{16,}');

/// "service_role" inside a JWT's base64 payload, at each of the three
/// possible byte alignments.
final RegExp _serviceRoleJwt = RegExp(
  r'eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]*'
  r'(c2VydmljZV9yb2xl|NlcnZpY2Vfcm9sZ|zZXJ2aWNlX3JvbG)',
);

/// Whether [content] holds a real-looking Supabase secret key.
bool containsSecretKey(String content) =>
    _secretKey.hasMatch(content) || _serviceRoleJwt.hasMatch(content);

void main() {
  final problems = <String>[];

  final migrations = Directory('supabase/migrations');
  if (migrations.existsSync()) {
    final files = migrations
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.sql'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    for (final file in files) {
      for (final p in checkMigration(file.readAsStringSync())) {
        problems.add('${file.path}: $p');
      }
    }
  }

  // Every tracked file, so ignored local files (env/*.json) aren't read.
  final tracked = Process.runSync('git', ['ls-files', '-z']);
  if (tracked.exitCode != 0) {
    problems.add('could not list files with git: ${tracked.stderr}');
  } else {
    for (final path in (tracked.stdout as String).split('\x00')) {
      if (path.isEmpty) continue;
      final file = File(path);
      if (!file.existsSync()) continue;
      final String content;
      try {
        content = file.readAsStringSync();
      } on FileSystemException {
        continue; // binary files (fonts, images)
      }
      if (containsSecretKey(content)) {
        problems.add(
          '$path: looks like a Supabase secret key. Secret keys bypass RLS '
          'and belong only in Edge Function secrets.',
        );
      }
    }
  }

  if (problems.isEmpty) {
    stdout.writeln('Supabase guardrails OK.');
    return;
  }
  for (final p in problems) {
    stderr.writeln('::error::$p');
  }
  exitCode = 1;
}
