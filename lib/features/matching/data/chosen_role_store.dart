import 'package:shared_preferences/shared_preferences.dart';

/// Where the role someone picked with "Start this plan" is kept (#23).
///
/// Only the role's id is stored. The name comes from the quiz content, so
/// a renamed role shows its new name.
abstract interface class ChosenRoleStore {
  /// The saved role id, or null if none was chosen.
  Future<String?> read();

  /// Saves [roleId], or forgets it when null.
  Future<void> write(String? roleId);
}

/// The phone's own storage. `SavedResultsSync` keeps it in step with the
/// account (#23).
class SharedPreferencesChosenRoleStore implements ChosenRoleStore {
  SharedPreferencesChosenRoleStore([this._injected]);

  /// Never rename: saved choices would be lost.
  static const String key = 'chosen_role';

  final SharedPreferencesAsync? _injected;

  // Created on first use, so building the app (as widget tests do) doesn't
  // need the platform plugin.
  late final SharedPreferencesAsync _prefs =
      _injected ?? SharedPreferencesAsync();

  @override
  Future<String?> read() => _prefs.getString(key);

  @override
  Future<void> write(String? roleId) =>
      roleId == null ? _prefs.remove(key) : _prefs.setString(key, roleId);
}

/// For tests.
class InMemoryChosenRoleStore implements ChosenRoleStore {
  InMemoryChosenRoleStore([this.saved]);

  String? saved;

  @override
  Future<String?> read() async => saved;

  @override
  Future<void> write(String? roleId) async => saved = roleId;
}
