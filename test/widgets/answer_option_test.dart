import 'package:career_switch/theme/app_theme.dart';
import 'package:career_switch/widgets/answer_option.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/pump_app.dart';

String _iconAsset(WidgetTester tester) {
  final picture = tester.widget<SvgPicture>(find.byType(SvgPicture));
  return (picture.bytesLoader as SvgAssetLoader).assetName;
}

BoxDecoration _decoration(WidgetTester tester) {
  final container = tester.widget<AnimatedContainer>(
    find.byType(AnimatedContainer),
  );
  return container.decoration! as BoxDecoration;
}

void main() {
  testWidgets('reports taps', (tester) async {
    var taps = 0;
    await pumpInApp(
      tester,
      AnswerOption(
        label: 'Admin or office work',
        selected: false,
        onTap: () => taps++,
      ),
    );

    await tester.tap(find.text('Admin or office work'));
    expect(taps, 1);
  });

  testWidgets('selected state matches Figma Selected=Yes', (tester) async {
    await pumpInApp(
      tester,
      AnswerOption(label: 'Admin', selected: true, onTap: () {}),
    );

    final decoration = _decoration(tester);
    final border = decoration.border! as Border;
    expect(decoration.color, AppColors.tealLight);
    expect(border.top.color, AppColors.teal);
    expect(border.top.width, AppSpacing.borderWidthSelected);
    expect(_iconAsset(tester), AnswerOption.selectedIcon);
  });

  testWidgets('unselected state matches Figma Selected=No', (tester) async {
    await pumpInApp(
      tester,
      AnswerOption(label: 'Admin', selected: false, onTap: () {}),
    );

    final decoration = _decoration(tester);
    final border = decoration.border! as Border;
    expect(decoration.color, AppColors.background);
    expect(border.top.color, AppColors.line);
    expect(border.top.width, AppSpacing.borderWidth);
    expect(_iconAsset(tester), AnswerOption.unselectedIcon);
  });

  testWidgets('is a selectable button for screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpInApp(
      tester,
      AnswerOption(label: 'Admin', selected: true, onTap: () {}),
    );

    expect(
      tester.getSemantics(find.byType(AnswerOption)),
      matchesSemantics(
        label: 'Admin',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        hasTapAction: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('meets the 48dp touch target', (tester) async {
    await pumpInApp(
      tester,
      AnswerOption(label: 'Admin', selected: false, onTap: () {}),
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  });
}
