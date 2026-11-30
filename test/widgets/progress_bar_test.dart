import 'package:career_switch/theme/app_theme.dart';
import 'package:career_switch/widgets/progress_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/pump_app.dart';

double _fillFactor(WidgetTester tester) => tester
    .widget<FractionallySizedBox>(find.byType(FractionallySizedBox))
    .widthFactor!;

void main() {
  group('percentText', () {
    test('rounds to a whole percentage', () {
      expect(ProgressBar.percentText(0.4), '40%');
      expect(ProgressBar.percentText(1 / 8), '13%');
    });

    test('clamps values outside 0 to 1', () {
      expect(ProgressBar.percentText(-1), '0%');
      expect(ProgressBar.percentText(2), '100%');
    });
  });

  testWidgets('track is 8dp tall and the fill matches the value', (
    tester,
  ) async {
    await pumpInApp(tester, const ProgressBar(value: 0.4));

    expect(_fillFactor(tester), 0.4);
    final fill = tester.getSize(
      find.descendant(
        of: find.byType(ProgressBar),
        matching: find.byType(DecoratedBox),
      ),
    );
    const trackWidth = 360 - 2 * AppSpacing.screenPadding;
    expect(fill.height, AppSpacing.progressHeight);
    expect(fill.width, closeTo(trackWidth * 0.4, 0.01));
  });

  testWidgets('clamps the fill', (tester) async {
    await pumpInApp(tester, const ProgressBar(value: 1.5));
    expect(_fillFactor(tester), 1);
  });

  testWidgets('shows the label under the bar', (tester) async {
    await pumpInApp(
      tester,
      const ProgressBar(value: 1 / 8, label: 'Question 1 of 8'),
    );
    expect(find.text('Question 1 of 8'), findsOneWidget);
  });

  testWidgets('announces label and percentage to screen readers', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpInApp(
      tester,
      const ProgressBar(value: 1 / 8, label: 'Question 1 of 8'),
    );

    expect(
      tester.getSemantics(find.byType(ProgressBar)),
      matchesSemantics(label: 'Question 1 of 8', value: '13%'),
    );
    handle.dispose();
  });

  testWidgets('announces a percentage when there is no label', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpInApp(tester, const ProgressBar(value: 0.4));

    expect(
      tester.getSemantics(find.byType(ProgressBar)),
      matchesSemantics(value: '40%'),
    );
    handle.dispose();
  });
}
