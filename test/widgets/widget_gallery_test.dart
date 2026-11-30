import 'package:career_switch/app.dart';
import 'package:career_switch/features/gallery/widget_gallery_screen.dart';
import 'package:career_switch/widgets/answer_option.dart';
import 'package:career_switch/widgets/app_buttons.dart';
import 'package:career_switch/widgets/app_card.dart';
import 'package:career_switch/widgets/progress_bar.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  test('gallery is off unless GALLERY=true is passed', () {
    expect(showWidgetGallery, isFalse);
  });

  testWidgets('shows every shared widget', (tester) async {
    await pumpInApp(tester, const WidgetGalleryScreen(), scroll: false);

    expect(find.byType(PrimaryButton), findsWidgets);
    expect(find.byType(SecondaryButton), findsWidgets);
    expect(find.byType(AnswerOption), findsWidgets);
    expect(find.byType(AppCard), findsWidgets);

    // The list builds lazily, so scroll down to build the progress bars.
    await tester.scrollUntilVisible(find.text('Question 1 of 8'), 200);
    expect(find.byType(ProgressBar), findsWidgets);
  });

  testWidgets('tapping an option selects it', (tester) async {
    await pumpInApp(tester, const WidgetGalleryScreen(), scroll: false);

    AnswerOption option(String label) => tester.widget<AnswerOption>(
          find.widgetWithText(AnswerOption, label),
        );

    await tester.tap(find.text('Retail or customer service'));
    await tester.pump();

    expect(option('Retail or customer service').selected, isTrue);
    expect(option('Admin or office work').selected, isFalse);
  });
}
