// Guards the release-hardening settings from #127. These aren't Dart code,
// so nothing else would notice if a later edit switched backups back on or
// attached the debug symbols to the public GitHub Release.
//
// Plain string and regex checks keep this free of extra packages: the files
// are small and their shape is fixed.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every storage area Android can back up or transfer. Excluding all of them
/// means nothing from the app's data leaves the phone.
const _allDomains = [
  'root',
  'file',
  'database',
  'sharedpref',
  'external',
  'device_root',
  'device_file',
  'device_database',
  'device_sharedpref',
];

String _read(String path) => File(path).readAsStringSync();

/// The text inside `<tag ...>...</tag>`, or null if the section is missing.
String? _section(String xml, String tag) =>
    RegExp('<$tag\\b[^>]*>(.*?)</$tag>', dotAll: true)
        .firstMatch(xml)
        ?.group(1);

/// Domains excluded as a whole (`path="."`) in [xml].
Set<String> _excludedDomains(String xml) => RegExp(
      r'<exclude\s+domain="([a-z_]+)"\s+path="\."\s*/>',
    ).allMatches(xml).map((m) => m.group(1)!).toSet();

void main() {
  group('Android backups are off', () {
    final manifest = _read('android/app/src/main/AndroidManifest.xml');

    test('the manifest turns backups off and points at the rules files', () {
      expect(manifest, contains('android:allowBackup="false"'));
      expect(
        manifest,
        contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
      );
      expect(
        manifest,
        contains('android:fullBackupContent="@xml/backup_rules"'),
      );
    });

    // Android 12+ reads these. A missing section means that kind of transfer
    // copies everything, so each one must be present and exclude every domain.
    final rules =
        _read('android/app/src/main/res/xml/data_extraction_rules.xml');
    for (final tag in [
      'cloud-backup',
      'device-transfer',
      'cross-platform-transfer',
    ]) {
      test('$tag excludes all app data', () {
        final section = _section(rules, tag);
        expect(section, isNotNull, reason: '<$tag> is missing');
        expect(section, isNot(contains('<include')));
        expect(_excludedDomains(section!), containsAll(_allDomains));
      });
    }

    // Android 11 and lower read this older format instead.
    test('full-backup-content excludes all app data', () {
      final legacy = _read('android/app/src/main/res/xml/backup_rules.xml');
      final section = _section(legacy, 'full-backup-content');
      expect(section, isNotNull);
      expect(section, isNot(contains('<include')));
      // The old format has no device_* domains.
      expect(
        _excludedDomains(section!),
        containsAll(_allDomains.where((d) => !d.startsWith('device_'))),
      );
    });
  });

  group('release builds are obfuscated', () {
    final workflow = _read('.github/workflows/release-android.yml');
    final flutterBuilds =
        RegExp(r'flutter build (appbundle|apk)[^\n]*(?:\n\s+--[^\n]*)*')
            .allMatches(workflow)
            .map((m) => m.group(0)!)
            .toList();

    test('both the App Bundle and the APK are built', () {
      expect(flutterBuilds, hasLength(2));
    });

    test('every release build is obfuscated with split debug info', () {
      for (final build in flutterBuilds) {
        expect(build, contains('--obfuscate'), reason: build);
        expect(
          build,
          matches(RegExp(r'--split-debug-info=build/symbols/')),
          reason: build,
        );
      }
    });

    test('symbols never go on the public GitHub Release', () {
      final release = RegExp(
        r'name: Create GitHub Release.*?(?=\n      - |\Z)',
        dotAll: true,
      ).firstMatch(workflow)!.group(0)!;
      expect(release, isNot(contains('symbols')));
      expect(release, isNot(contains('.apk')));
    });

    test('symbols are kept as a short-lived private workflow artifact', () {
      final upload = RegExp(
        r'name: Keep debug symbols.*?(?=\n      - |\Z)',
        dotAll: true,
      ).firstMatch(workflow);
      expect(upload, isNotNull);
      expect(upload!.group(0), contains('actions/upload-artifact@'));
      expect(upload.group(0), contains('path: build/symbols'));
      expect(upload.group(0), contains('retention-days:'));
    });
  });
}
