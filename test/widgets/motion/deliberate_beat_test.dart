import 'package:career_switch/widgets/motion/deliberate_beat.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const beat = Duration(milliseconds: 2000);

  Future<void> pumpBeat(
    WidgetTester tester, {
    required bool ready,
    bool disableAnimations = false,
  }) {
    return tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: DeliberateBeat(
            minimum: beat,
            ready: ready,
            loader: (context, _) => const Text('loader'),
            builder: (context) => const Text('content'),
          ),
        ),
      ),
    );
  }

  testWidgets('shows the loader for the whole beat, even when ready',
      (tester) async {
    await pumpBeat(tester, ready: true);
    expect(find.text('loader'), findsOneWidget);

    await tester.pump(beat - const Duration(milliseconds: 1));
    expect(find.text('loader'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1));
    expect(find.text('content'), findsOneWidget);
    expect(find.text('loader'), findsNothing);
  });

  testWidgets('keeps the loader after the beat until the content is ready',
      (tester) async {
    await pumpBeat(tester, ready: false);
    await tester.pump(beat * 2);
    expect(find.text('loader'), findsOneWidget);

    await pumpBeat(tester, ready: true);
    expect(find.text('content'), findsOneWidget);
  });

  testWidgets('skips the beat when the phone removes animations',
      (tester) async {
    await pumpBeat(tester, ready: true, disableAnimations: true);
    expect(find.text('content'), findsOneWidget);
  });

  testWidgets('still waits for the content when animations are removed',
      (tester) async {
    await pumpBeat(tester, ready: false, disableAnimations: true);
    expect(find.text('loader'), findsOneWidget);
  });

  testWidgets('a zero beat shows the content at once', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: DeliberateBeat(
          minimum: Duration.zero,
          ready: true,
          loader: (context, _) => const Text('loader'),
          builder: (context) => const Text('content'),
        ),
      ),
    );
    expect(find.text('content'), findsOneWidget);
  });

  testWidgets('with no minimum, the loader ends the beat itself',
      (tester) async {
    late VoidCallback endBeat;
    Widget beat() => Directionality(
          textDirection: TextDirection.ltr,
          child: DeliberateBeat(
            ready: true,
            loader: (context, end) {
              endBeat = end;
              return const Text('loader');
            },
            builder: (context) => const Text('content'),
          ),
        );
    await tester.pumpWidget(beat());
    await tester.pump(const Duration(seconds: 30));
    expect(find.text('loader'), findsOneWidget, reason: 'no timer');

    endBeat();
    await tester.pump();
    expect(find.text('content'), findsOneWidget);
  });
}
