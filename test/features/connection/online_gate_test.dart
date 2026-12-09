import 'package:career_switch/features/connection/presentation/connection_session.dart';
import 'package:career_switch/features/connection/presentation/online_gate.dart';
import 'package:career_switch/widgets/offline_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';
import 'connection_session_test.dart' show FakeConnectionMonitor;

void main() {
  Future<FakeConnectionMonitor> pumpGate(
    WidgetTester tester, {
    required bool online,
    double textScale = 1,
  }) async {
    final monitor = FakeConnectionMonitor(online: online);
    final session = ConnectionSession(monitor);
    addTearDown(session.dispose);
    await pumpInApp(
      tester,
      ConnectionScope(
        session: session,
        child: const OnlineGate(child: Text('the form')),
      ),
      textScale: textScale,
      scroll: false,
    );
    await tester.pumpAndSettle();
    return monitor;
  }

  testWidgets('online: shows the screen', (tester) async {
    await pumpGate(tester, online: true);
    expect(find.text('the form'), findsOneWidget);
    expect(find.byType(OfflineView), findsNothing);
  });

  testWidgets('offline: shows the paper plane instead', (tester) async {
    await pumpGate(tester, online: false);
    expect(find.text('the form'), findsNothing);
    expect(find.byType(OfflineView), findsOneWidget);
    expect(find.text(OnlineGate.title), findsOneWidget);
    expect(find.text(OnlineGate.message), findsOneWidget);
  });

  testWidgets('comes back by itself when the connection returns',
      (tester) async {
    final monitor = await pumpGate(tester, online: false);
    monitor.set(true);
    await tester.pumpAndSettle();
    expect(find.text('the form'), findsOneWidget);
  });

  testWidgets('"Try again" checks again', (tester) async {
    final monitor = await pumpGate(tester, online: false);
    monitor.online = true;
    await tester.tap(find.text(OnlineGate.retryLabel));
    await tester.pumpAndSettle();
    expect(find.text('the form'), findsOneWidget);
  });

  testWidgets('offline view fits at 200% text', (tester) async {
    await pumpGate(tester, online: false, textScale: 2);
    expect(tester.takeException(), isNull);
  });
}
