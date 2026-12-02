import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The path of the screen on top, such as `/quiz/1`.
///
/// Read from that screen's own [GoRouterState]: after a `push`, go_router
/// leaves `routerDelegate.currentConfiguration.uri` on the base location.
/// Screens below the top one are offstage, and finders skip offstage
/// widgets, so the only [Scaffold] found is the top screen's.
String currentPath(WidgetTester tester) =>
    GoRouterState.of(tester.element(find.byType(Scaffold))).uri.path;

/// Presses the Android system back button and waits for the animation.
Future<void> pressAndroidBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}
