import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/pay_copy.dart';
import '../domain/region.dart';
import '../domain/salary_parser.dart';

/// Where the pay data and wording live (see docs/salary-data.md).
const String roleSalariesAssetPath = 'assets/roles/roles.json';
const String payCopyAssetPath = 'assets/pay/pay_copy.json';

/// Loads and checks the bundled salary data. Throws
/// [SalaryFormatException] if it is broken.
Future<RoleSalaries> loadRoleSalaries(AssetBundle bundle) async =>
    parseRoleSalaries(
      await bundle.loadString(roleSalariesAssetPath, cache: false),
    );

/// Loads the region step and pay wording.
Future<PayCopy> loadPayCopy(AssetBundle bundle) async =>
    parsePayCopy(await bundle.loadString(payCopyAssetPath, cache: false));

/// Keeps the chosen [Region] on this device.
///
/// An interface, so widget tests use [InMemoryRegionStore] and never touch
/// the platform plugin.
abstract interface class RegionStore {
  /// The saved region, or null if none was chosen (or it was skipped).
  Future<Region?> read();

  /// Saves [region], or forgets the saved one when null.
  Future<void> write(Region? region);
}

/// The real store: shared_preferences, on the device only.
///
/// Uses [SharedPreferencesAsync], the plugin's current API: every call goes
/// straight to the platform store, with no in-memory cache that could go
/// stale. Only the region id is stored, never a location.
class SharedPreferencesRegionStore implements RegionStore {
  SharedPreferencesRegionStore([this._injected]);

  /// Never rename: saved choices would be lost.
  static const String key = 'region';

  final SharedPreferencesAsync? _injected;

  // Created on first use, not in the constructor: building the app (as
  // widget tests do) must not need the platform plugin.
  late final SharedPreferencesAsync _prefs =
      _injected ?? SharedPreferencesAsync();

  @override
  Future<Region?> read() async => Region.fromId(await _prefs.getString(key));

  @override
  Future<void> write(Region? region) =>
      region == null ? _prefs.remove(key) : _prefs.setString(key, region.id);
}

/// A store that forgets everything when the app closes. For tests.
class InMemoryRegionStore implements RegionStore {
  InMemoryRegionStore([this.saved]);

  Region? saved;

  @override
  Future<Region?> read() async => saved;

  @override
  Future<void> write(Region? region) async => saved = region;
}
