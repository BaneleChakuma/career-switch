import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/consent.dart';
import '../domain/privacy_content.dart';

/// Where the consent questions and privacy policy live.
const String privacyAssetPath = 'assets/legal/privacy.json';

Future<PrivacyContent> loadPrivacyContent(AssetBundle bundle) async =>
    parsePrivacyContent(
      await bundle.loadString(privacyAssetPath, cache: false),
    );

/// Keeps the person's consent decisions on the phone. Once accounts exist
/// (#21, #23), the record is also sent when the account is created.
abstract interface class ConsentStore {
  Future<ConsentRecord> read();

  Future<void> write(ConsentRecord record);
}

class SharedPreferencesConsentStore implements ConsentStore {
  SharedPreferencesConsentStore([this._injected]);

  static const String key = 'consent';

  final SharedPreferencesAsync? _injected;

  // Created on first use, so building the app in a widget test doesn't
  // need the platform plugin.
  late final SharedPreferencesAsync _prefs =
      _injected ?? SharedPreferencesAsync();

  @override
  Future<ConsentRecord> read() async =>
      ConsentRecord.decode(await _prefs.getString(key));

  @override
  Future<void> write(ConsentRecord record) =>
      _prefs.setString(key, record.encode());
}

class InMemoryConsentStore implements ConsentStore {
  InMemoryConsentStore([ConsentRecord? saved])
      : saved = saved ?? ConsentRecord();

  ConsentRecord saved;

  @override
  Future<ConsentRecord> read() async => saved;

  @override
  Future<void> write(ConsentRecord record) async => saved = record;
}
