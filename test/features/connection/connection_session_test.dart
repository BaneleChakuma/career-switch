import 'dart:async';

import 'package:career_switch/features/connection/data/connection_monitor.dart';
import 'package:career_switch/features/connection/presentation/connection_session.dart';
import 'package:flutter_test/flutter_test.dart';

/// A phone whose connection the test switches on and off.
class FakeConnectionMonitor implements ConnectionMonitor {
  FakeConnectionMonitor({this.online = true});

  bool online;
  int checks = 0;
  final _changes = StreamController<bool>.broadcast();

  void set(bool value) {
    online = value;
    _changes.add(value);
  }

  @override
  Future<bool> check() async {
    checks++;
    return online;
  }

  @override
  Stream<bool> get changes => _changes.stream;
}

void main() {
  test('counts as online until the first check answers', () {
    final session = ConnectionSession(FakeConnectionMonitor(online: false));
    addTearDown(session.dispose);
    expect(session.isOffline, isFalse);
  });

  test('the first check says the phone is offline', () async {
    final session = ConnectionSession(FakeConnectionMonitor(online: false));
    addTearDown(session.dispose);
    await pumpEventQueue();
    expect(session.isOffline, isTrue);
  });

  test('follows the phone going offline and back', () async {
    final monitor = FakeConnectionMonitor();
    final session = ConnectionSession(monitor);
    addTearDown(session.dispose);
    var notified = 0;
    session.addListener(() => notified++);
    await pumpEventQueue();

    monitor.set(false);
    await pumpEventQueue();
    expect(session.isOffline, isTrue);

    monitor.set(true);
    await pumpEventQueue();
    expect(session.isOffline, isFalse);
    expect(notified, 2);
  });

  test('retry checks again', () async {
    final monitor = FakeConnectionMonitor(online: false);
    final session = ConnectionSession(monitor);
    addTearDown(session.dispose);
    await pumpEventQueue();

    monitor.online = true; // Back, but the phone hasn't said so yet.
    await session.retry();
    expect(session.isOffline, isFalse);
    expect(monitor.checks, 2);
  });

  test('a phone that never reports stays online', () async {
    final session = ConnectionSession(const AlwaysOnline());
    addTearDown(session.dispose);
    await pumpEventQueue();
    expect(session.isOffline, isFalse);
  });
}
