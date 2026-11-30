import 'package:career_switch/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Pumps [child] inside the real app theme on a phone-sized screen
/// (360 x 800, the Figma frame size), at the given [textScale].
Future<void> pumpInApp(
  WidgetTester tester,
  Widget child, {
  double textScale = 1,
  bool scroll = true,
}) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(360, 800),
          textScaler: TextScaler.linear(textScale),
        ),
        child: Scaffold(
          body: scroll
              ? SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.screenPadding),
                  child: child,
                )
              : child,
        ),
      ),
    ),
  );
}
