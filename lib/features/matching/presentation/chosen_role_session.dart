import 'package:material_ui/material_ui.dart';

import '../data/chosen_role_store.dart';

/// The role this person picked with "Start this plan" (#23), shown on
/// Profile as their target role.
class ChosenRoleSession extends ChangeNotifier {
  /// Reads the saved choice from [store].
  ChosenRoleSession(this._store) {
    _load();
  }

  final ChosenRoleStore _store;
  String? _roleId;
  bool _disposed = false;

  /// Whether the saved choice has been read (or a new one made).
  bool get isLoaded => _loaded;
  bool _loaded = false;

  /// Whether a role was picked since the app opened, so it's newer than
  /// one saved with the account.
  bool get pickedThisRun => _chosen && _roleId != null;

  /// True once [choose] has run, so a slow load can't undo it.
  bool _chosen = false;

  /// The chosen role's id, or null if none was chosen.
  String? get roleId => _roleId;

  Future<void> _load() async {
    String? saved;
    try {
      saved = await _store.read();
    } catch (error) {
      // Not worth blocking anyone: they can pick the plan again.
      debugPrint('Chosen role could not be read: $error');
    }
    // A choice made while this was loading (even "none", on log out)
    // wins over the saved one.
    if (_disposed || _chosen) return;
    _loaded = true;
    _roleId = saved;
    notifyListeners();
  }

  /// Saves [roleId] on the phone, or forgets it when null (log out).
  Future<void> choose(String? roleId) async {
    _chosen = true;
    _loaded = true;
    _roleId = roleId;
    if (!_disposed) notifyListeners();
    try {
      await _store.write(roleId);
    } catch (error) {
      // Still shown for this run; it just won't be remembered.
      debugPrint('Chosen role could not be saved: $error');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class ChosenRoleScope extends InheritedNotifier<ChosenRoleSession> {
  const ChosenRoleScope({
    super.key,
    required ChosenRoleSession session,
    required super.child,
  }) : super(notifier: session);

  static ChosenRoleSession of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ChosenRoleScope>();
    assert(scope != null, 'No ChosenRoleScope above this widget');
    return scope!.notifier!;
  }

  /// For callbacks such as button presses: reads without rebuilding.
  static ChosenRoleSession read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<ChosenRoleScope>();
    assert(scope != null, 'No ChosenRoleScope above this widget');
    return scope!.notifier!;
  }
}
