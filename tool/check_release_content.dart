// Checks content that must be finished before a release reaches users.
// Run by .github/workflows/release-android.yml: `dart run tool/check_release_content.dart`.
//
// Kept separate from the tests on purpose: during development an empty
// privacy email is fine, but a public build must have one (POPIA asks for
// a way to contact the responsible party).
import 'dart:convert';
import 'dart:io';

void main() {
  final problems = <String>[];

  final privacy =
      jsonDecode(File('assets/legal/privacy.json').readAsStringSync())
          as Map<String, Object?>;
  if ((privacy['contactEmail'] as String? ?? '').trim().isEmpty) {
    problems.add(
      'assets/legal/privacy.json: contactEmail is empty. The privacy policy '
      'must give an email address for privacy requests before release.',
    );
  }

  if (problems.isEmpty) {
    stdout.writeln('Release content OK.');
    return;
  }
  for (final problem in problems) {
    stderr.writeln('::error::$problem');
  }
  exitCode = 1;
}
