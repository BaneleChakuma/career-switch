import 'package:connectivity_plus/connectivity_plus.dart';

/// Whether the phone has a network: Wi-Fi, mobile data or anything else.
///
/// An interface, so tests can switch the connection on and off without
/// the plugin (the same idea as `AuthRepository`).
abstract class ConnectionMonitor {
  /// True when the phone has any network right now.
  Future<bool> check();

  /// Emits whenever the phone gains or loses its network.
  Stream<bool> get changes;
}

/// Never offline. The app's default, so tests (where the plugin can't run)
/// behave as before; main() passes [DeviceConnectionMonitor].
class AlwaysOnline implements ConnectionMonitor {
  const AlwaysOnline();

  @override
  Future<bool> check() async => true;

  @override
  Stream<bool> get changes => const Stream.empty();
}

/// The phone's own network state, from `connectivity_plus`.
///
/// It says whether Wi-Fi or data is on, not whether the internet answers:
/// a Wi-Fi with no internet still counts as online, and the account
/// screens' own "couldn't reach the server" message covers that case.
class DeviceConnectionMonitor implements ConnectionMonitor {
  DeviceConnectionMonitor([Connectivity? connectivity])
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Future<bool> check() async => _isOnline(
        await _connectivity.checkConnectivity(),
      );

  @override
  Stream<bool> get changes =>
      _connectivity.onConnectivityChanged.map(_isOnline).distinct();

  static bool _isOnline(List<ConnectivityResult> results) =>
      results.any((result) => result != ConnectivityResult.none);
}
