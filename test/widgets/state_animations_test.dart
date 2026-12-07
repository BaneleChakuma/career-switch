import 'package:career_switch/widgets/app_buttons.dart';
import 'package:career_switch/widgets/matching_shuffle.dart';
import 'package:career_switch/widgets/offline_view.dart';
import 'package:career_switch/widgets/stepping_stones_loader.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/pump_app.dart';

/// The loading, finding-matches and offline animations (#196).
void main() {
  group('SteppingStonesLoader', () {
    testWidgets('shows and announces what is loading', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpInApp(
        tester,
        const SteppingStonesLoader(
          label: 'Loading the quiz',
          delay: Duration.zero,
          animate: false,
        ),
      );

      expect(find.text('Loading the quiz'), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(SteppingStonesLoader)),
        matchesSemantics(label: 'Loading the quiz', isLiveRegion: true),
      );
      semantics.dispose();
    });

    testWidgets('waits a moment, so a fast load never flashes', (tester) async {
      await pumpInApp(
        tester,
        const SteppingStonesLoader(label: 'Loading the quiz', animate: false),
      );
      final opacity = find.byType(AnimatedOpacity);
      expect(tester.widget<AnimatedOpacity>(opacity).opacity, 0);

      await tester.pump(SteppingStonesLoader.defaultDelay);
      expect(tester.widget<AnimatedOpacity>(opacity).opacity, 1);
    });

    testWidgets('moves, then stops after a few loops', (tester) async {
      await pumpInApp(
        tester,
        const SteppingStonesLoader(
          label: 'Loading the quiz',
          delay: Duration.zero,
        ),
      );
      expect(tester.hasRunningAnimations, isTrue);

      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('MatchingShuffle', () {
    testWidgets('announces the search and names no roles', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpInApp(
        tester,
        const MatchingShuffle(
          label: 'Finding roles that fit you',
          delay: Duration.zero,
          animate: false,
        ),
      );

      expect(find.byType(Text), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(MatchingShuffle)),
        matchesSemantics(
          label: 'Finding roles that fit you',
          isLiveRegion: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('shuffles, then stops after a few loops', (tester) async {
      await pumpInApp(
        tester,
        const MatchingShuffle(
          label: 'Finding roles that fit you',
          delay: Duration.zero,
        ),
      );
      expect(tester.hasRunningAnimations, isTrue);

      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('OfflineView', () {
    testWidgets('shows the title as a heading and retries on tap',
        (tester) async {
      final semantics = tester.ensureSemantics();
      var retries = 0;
      await pumpInApp(
        tester,
        OfflineView(
          title: 'No connection right now',
          message: 'Check your data or Wi-Fi, then try again.',
          retryLabel: 'Try again',
          onRetry: () => retries++,
          animate: false,
        ),
      );

      expect(
        tester.getSemantics(find.text('No connection right now')),
        matchesSemantics(label: 'No connection right now', isHeader: true),
      );
      expect(
        find.text('Check your data or Wi-Fi, then try again.'),
        findsOneWidget,
      );

      await tester.tap(find.widgetWithText(SecondaryButton, 'Try again'));
      expect(retries, 1);
      semantics.dispose();
    });

    testWidgets('the plane stands still when animations are off',
        (tester) async {
      await pumpInApp(
        tester,
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: OfflineView(
              title: 'No connection right now',
              message: 'Check your data or Wi-Fi, then try again.',
              retryLabel: 'Try again',
              onRetry: () {},
            ),
          ),
        ),
      );

      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
