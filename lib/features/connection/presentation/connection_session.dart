import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/connection_monitor.dart';

/// Whether the phone is offline, for screens that need the internet.
///
/// Counts as online until the phone says otherwise, so a screen never
/// flashes the offline view while the first check runs.
class ConnectionSession extends ChangeNotifier {
  ConnectionSession(this._monitor) {
    _subscription = _monitor.changes.listen(_set);
    unawaited(retry());
  }

  final ConnectionMonitor _monitor;
  late final StreamSubscription<bool> _subscription;
  bool _offline = false;
  bool _disposed = false;

  bool get isOffline => _offline;

  /// Asks the phone again, as "Try again" does.
  Future<void> retry() async {
    final online = await _monitor.check();
    _set(online);
  }

  void _set(bool online) {
    if (_disposed || _offline == !online) return;
    _offline = !online;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription.cancel());
    super.dispose();
  }
}

class ConnectionScope extends InheritedNotifier<ConnectionSession> {
  const ConnectionScope({
    super.key,
    required ConnectionSession session,
    required super.child,
  }) : super(notifier: session);

  static ConnectionSession of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ConnectionScope>();
    assert(scope != null, 'No ConnectionScope above this widget');
    return scope!.notifier!;
  }

  /// For callbacks such as button presses: reads without rebuilding.
  static ConnectionSession read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<ConnectionScope>();
    assert(scope != null, 'No ConnectionScope above this widget');
    return scope!.notifier!;
  }
}
