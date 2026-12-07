import 'package:career_switch/theme/app_theme.dart';
import 'package:career_switch/widgets/app_buttons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/pump_app.dart';

void main() {
  group('PrimaryButton', () {
    testWidgets('shows its label and reports taps', (tester) async {
      var taps = 0;
      await pumpInApp(
        tester,
        PrimaryButton(label: 'Start the quiz', onPressed: () => taps++),
      );

      await tester.tap(find.text('Start the quiz'));
      expect(taps, 1);
    });

    testWidgets('is full width and 52dp tall, like Figma', (tester) async {
      await pumpInApp(tester, PrimaryButton(label: 'Go', onPressed: () {}));

      final size = tester.getSize(find.byType(FilledButton));
      expect(size.height, AppSpacing.buttonHeight);
      expect(size.width, 360 - 2 * AppSpacing.screenPadding);
    });

    testWidgets('is disabled when onPressed is null', (tester) async {
      await pumpInApp(
        tester,
        const PrimaryButton(label: 'Go', onPressed: null),
      );

      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.enabled, isFalse);
    });

    testWidgets('meets accessibility guidelines', (tester) async {
      await pumpInApp(tester, PrimaryButton(label: 'Go', onPressed: () {}));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  });

  group('SecondaryButton', () {
    testWidgets('shows its label and reports taps', (tester) async {
      var taps = 0;
      await pumpInApp(
        tester,
        SecondaryButton(label: 'I have an account', onPressed: () => taps++),
      );

      await tester.tap(find.text('I have an account'));
      expect(taps, 1);
    });

    testWidgets('has a 1.5dp teal border, like Figma', (tester) async {
      await pumpInApp(tester, SecondaryButton(label: 'Go', onPressed: () {}));

      final button = tester.widget<OutlinedButton>(
        find.byType(OutlinedButton),
      );
      final side = button.style!.side!.resolve({})!;
      expect(side.color, AppColors.teal);
      expect(side.width, AppSpacing.secondaryBorderWidth);
      expect(
        tester.getSize(find.byType(OutlinedButton)).height,
        AppSpacing.buttonHeight,
      );
    });

    testWidgets('is disabled when onPressed is null', (tester) async {
      await pumpInApp(
        tester,
        const SecondaryButton(label: 'Go', onPressed: null),
      );

      final button = tester.widget<OutlinedButton>(
        find.byType(OutlinedButton),
      );
      expect(button.enabled, isFalse);
    });

    testWidgets('meets accessibility guidelines', (tester) async {
      await pumpInApp(tester, SecondaryButton(label: 'Go', onPressed: () {}));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  });

  group('AppTextButton', () {
    testWidgets('is teal, full width and at least 48dp tall', (tester) async {
      var taps = 0;
      await pumpInApp(
        tester,
        AppTextButton(label: 'Start again', onPressed: () => taps++),
      );

      final button = tester.widget<TextButton>(find.byType(TextButton));
      expect(button.style!.foregroundColor!.resolve({}), AppColors.teal);
      final size = tester.getSize(find.byType(TextButton));
      expect(size.height, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
      expect(size.width, 360 - 2 * AppSpacing.screenPadding);

      await tester.tap(find.text('Start again'));
      expect(taps, 1);
    });

    testWidgets('inline, it fits its label but is still 48dp to tap', (
      tester,
    ) async {
      await pumpInApp(
        tester,
        Row(
          children: [
            const Text('New here?'),
            AppTextButton(
              label: 'Go',
              onPressed: () {},
              fullWidth: false,
            ),
          ],
        ),
      );

      final size = tester.getSize(find.byType(TextButton));
      expect(size.width, lessThan(360 / 2));
      expect(size.width, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
      expect(size.height, greaterThanOrEqualTo(AppSpacing.minTouchTarget));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    });

    testWidgets('meets accessibility guidelines', (tester) async {
      await pumpInApp(tester, AppTextButton(label: 'Go', onPressed: () {}));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    });
  });
}
