import 'package:career_switch/features/connection/presentation/connection_session.dart';
import 'package:career_switch/features/connection/presentation/offline_banner.dart';
import 'package:career_switch/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'connection_session_test.dart' show FakeConnectionMonitor;

void main() {
  Future<FakeConnectionMonitor> pumpBanner(
    WidgetTester tester, {
    bool online = true,
    double textScale = 1,
  }) async {
    final monitor = FakeConnectionMonitor(online: online);
    final session = ConnectionSession(monitor);
    addTearDown(session.dispose);
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: ConnectionScope(
            session: session,
            child: OfflineBanner(child: child!),
          ),
        ),
        home: const Scaffold(body: Text('the screen')),
      ),
    );
    await tester.pumpAndSettle();
    return monitor;
  }

  testWidgets('online: no banner', (tester) async {
    await pumpBanner(tester);
    expect(find.text(OfflineBanner.offlineMessage), findsNothing);
    expect(find.text('the screen'), findsOneWidget);
  });

  testWidgets('going offline drops the banner in, on any screen',
      (tester) async {
    final monitor = await pumpBanner(tester);
    monitor.set(false);
    await tester.pumpAndSettle();
    expect(find.text(OfflineBanner.offlineMessage), findsOneWidget);
    expect(find.text('the screen'), findsOneWidget);
  });

  testWidgets('starting offline shows it too', (tester) async {
    await pumpBanner(tester, online: false);
    expect(find.text(OfflineBanner.offlineMessage), findsOneWidget);
  });

  testWidgets('back online says so, then goes away', (tester) async {
    final monitor = await pumpBanner(tester, online: false);
    monitor.set(true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(OfflineBanner.backOnlineMessage), findsOneWidget);
    expect(find.text(OfflineBanner.offlineMessage), findsNothing);

    await tester.pump(OfflineBanner.backOnlineFor);
    await tester.pumpAndSettle();
    expect(find.text(OfflineBanner.backOnlineMessage), findsNothing);
  });

  testWidgets('tapping it hides it until the next time', (tester) async {
    final monitor = await pumpBanner(tester, online: false);
    await tester.tap(find.text(OfflineBanner.offlineMessage));
    await tester.pumpAndSettle();
    expect(find.text(OfflineBanner.offlineMessage), findsNothing);

    monitor.set(true);
    await tester.pumpAndSettle();
    monitor.set(false);
    await tester.pumpAndSettle();
    expect(find.text(OfflineBanner.offlineMessage), findsOneWidget);
  });

  testWidgets('screen readers hear it as it appears', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpBanner(tester, online: false);
    expect(
      tester.getSemantics(find.text(OfflineBanner.offlineMessage)),
      isSemantics(isLiveRegion: true, isButton: true, hasTapAction: true),
    );
    handle.dispose();
  });

  testWidgets('fits at 200% text', (tester) async {
    await pumpBanner(tester, online: false, textScale: 2);
    expect(tester.takeException(), isNull);
  });
}
