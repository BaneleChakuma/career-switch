import 'package:career_switch/features/errors/not_found_screen.dart';
import 'package:career_switch/features/gallery/widget_gallery_screen.dart';
import 'package:career_switch/features/onboarding/welcome_screen.dart';
import 'package:career_switch/features/placeholders/placeholder_screen.dart';
import 'package:career_switch/widgets/answer_option.dart';
import 'package:career_switch/widgets/app_buttons.dart';
import 'package:career_switch/widgets/app_card.dart';
import 'package:career_switch/widgets/matching_shuffle.dart';
import 'package:career_switch/widgets/offline_view.dart';
import 'package:career_switch/widgets/progress_bar.dart';
import 'package:career_switch/widgets/stepping_stones_loader.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/pump_app.dart';

/// Acceptance criterion for #4: at 200% text scale nothing overflows or
/// clips. A RenderFlex overflow is reported as an exception in tests, so
/// `takeException()` returning null means the layout fitted.
void main() {
  const longLabel = 'Retail, hospitality or customer service work';

  final widgets = <String, Widget>{
    'PrimaryButton': PrimaryButton(label: longLabel, onPressed: () {}),
    'SecondaryButton': SecondaryButton(label: longLabel, onPressed: () {}),
    'AppTextButton': AppTextButton(label: longLabel, onPressed: () {}),
    'AnswerOption (unselected)': AnswerOption(
      label: longLabel,
      selected: false,
      onTap: () {},
    ),
    'AnswerOption (selected)': AnswerOption(
      label: longLabel,
      selected: true,
      onTap: () {},
    ),
    'AppCard': const AppCard(highlight: true, child: Text(longLabel)),
    'ProgressBar': const ProgressBar(value: 0.5, label: 'Question 4 of 8'),
    'SteppingStonesLoader': const SteppingStonesLoader(
      label: longLabel,
      message: longLabel,
      delay: Duration.zero,
      animate: false,
    ),
    'MatchingShuffle': const MatchingShuffle(
      label: longLabel,
      message: longLabel,
      delay: Duration.zero,
      animate: false,
      fitLabels: [longLabel, longLabel, longLabel],
    ),
    'OfflineView': OfflineView(
      title: longLabel,
      message: longLabel,
      retryLabel: longLabel,
      onRetry: () {},
      animate: false,
    ),
  };

  for (final MapEntry(key: name, value: widget) in widgets.entries) {
    testWidgets('$name does not overflow at 200% text', (tester) async {
      await pumpInApp(tester, widget, textScale: 2);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Welcome screen does not overflow at 200% text', (tester) async {
    await pumpInApp(
      tester,
      const WelcomeScreen(),
      textScale: 2,
      scroll: false,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Widget gallery does not overflow at 200% text', (tester) async {
    await pumpInApp(
      tester,
      const WidgetGalleryScreen(),
      textScale: 2,
      scroll: false,
    );
    expect(tester.takeException(), isNull);
  });

  final screens = <String, Widget>{
    'Placeholder screen': const PlaceholderScreen(
      title: '03 Quiz Q2 – Main tasks',
      next: '/matches',
    ),
    'Not found screen': const NotFoundScreen(),
  };

  for (final MapEntry(key: name, value: screen) in screens.entries) {
    testWidgets('$name does not overflow at 200% text', (tester) async {
      await pumpInApp(tester, screen, textScale: 2, scroll: false);
      expect(tester.takeException(), isNull);
    });
  }
}
