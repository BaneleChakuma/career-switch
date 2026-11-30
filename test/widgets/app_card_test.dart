import 'package:career_switch/theme/app_theme.dart';
import 'package:career_switch/widgets/app_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/pump_app.dart';

BoxDecoration _decoration(WidgetTester tester) =>
    tester.widget<Ink>(find.byType(Ink)).decoration! as BoxDecoration;

void main() {
  testWidgets('shows its child', (tester) async {
    await pumpInApp(tester, const AppCard(child: Text('QA Tester')));
    expect(find.text('QA Tester'), findsOneWidget);
  });

  testWidgets('default style matches Figma: 1dp grey border, radius 16', (
    tester,
  ) async {
    await pumpInApp(tester, const AppCard(child: Text('Card')));

    final decoration = _decoration(tester);
    final border = decoration.border! as Border;
    expect(decoration.color, AppColors.background);
    expect(border.top.color, AppColors.line);
    expect(border.top.width, AppSpacing.borderWidth);
    expect(
      decoration.borderRadius,
      BorderRadius.circular(AppSpacing.cardRadius),
    );
  });

  testWidgets('highlight style matches Figma: 2dp teal border, light teal', (
    tester,
  ) async {
    await pumpInApp(
      tester,
      const AppCard(highlight: true, child: Text('Card')),
    );

    final decoration = _decoration(tester);
    final border = decoration.border! as Border;
    expect(decoration.color, AppColors.tealLight);
    expect(border.top.color, AppColors.teal);
    expect(border.top.width, AppSpacing.borderWidthSelected);
  });

  testWidgets('is not tappable without onTap', (tester) async {
    await pumpInApp(tester, const AppCard(child: Text('Card')));
    expect(find.byType(InkWell), findsNothing);
  });

  testWidgets('reports taps and is a button for screen readers', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await pumpInApp(
      tester,
      AppCard(onTap: () => taps++, child: const Text('QA Tester')),
    );

    await tester.tap(find.text('QA Tester'));
    expect(taps, 1);
    expect(
      tester.getSemantics(find.text('QA Tester')),
      matchesSemantics(
        label: 'QA Tester',
        isButton: true,
        hasTapAction: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );
    handle.dispose();
  });
}
