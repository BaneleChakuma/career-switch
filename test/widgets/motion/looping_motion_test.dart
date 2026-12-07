import 'package:career_switch/widgets/motion/looping_motion.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _cycle = Duration(seconds: 1);

/// A LoopingMotion that records each frame it builds as (t, still).
Widget _motion(
  List<(double, bool)> frames, {
  Duration delay = Duration.zero,
  bool? animate,
  bool removeAnimations = false,
}) {
  return MediaQuery(
    data: MediaQueryData(disableAnimations: removeAnimations),
    child: LoopingMotion(
      cycle: _cycle,
      loops: 2,
      delay: delay,
      animate: animate,
      builder: (context, t, still) {
        frames.add((t, still));
        return const SizedBox.square(dimension: 10);
      },
    ),
  );
}

double _opacity(WidgetTester tester) =>
    tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity;

void main() {
  testWidgets('plays its loops, then rests on the still frame', (tester) async {
    final frames = <(double, bool)>[];
    await tester.pumpWidget(_motion(frames));

    expect(tester.hasRunningAnimations, isTrue);
    await tester.pump(_cycle ~/ 2);
    expect(frames.last.$1, greaterThan(0));
    expect(frames.last.$2, isFalse);

    // Two loops, then it stops by itself.
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
    expect(frames.last.$2, isTrue);
  });

  testWidgets('stands still when the phone says to remove animations',
      (tester) async {
    final frames = <(double, bool)>[];
    await tester.pumpWidget(_motion(frames, removeAnimations: true));

    expect(tester.hasRunningAnimations, isFalse);
    expect(frames, isNotEmpty);
    expect(frames.every((frame) => frame.$2), isTrue);
  });

  testWidgets('animate: false stands still too', (tester) async {
    final frames = <(double, bool)>[];
    await tester.pumpWidget(_motion(frames, animate: false));

    expect(tester.hasRunningAnimations, isFalse);
    expect(frames.every((frame) => frame.$2), isTrue);
  });

  testWidgets('shows nothing until its delay has passed', (tester) async {
    final frames = <(double, bool)>[];
    const delay = Duration(milliseconds: 300);
    await tester.pumpWidget(_motion(frames, delay: delay, animate: false));
    expect(_opacity(tester), 0);

    await tester.pump(delay);
    expect(_opacity(tester), 1);
  });

  testWidgets('a load that ends before the delay leaves no timer behind',
      (tester) async {
    final frames = <(double, bool)>[];
    await tester.pumpWidget(
      _motion(frames, delay: const Duration(milliseconds: 300)),
    );
    await tester.pumpWidget(const SizedBox());
    // The test would fail here if the delay's timer were still pending.
  });
}
