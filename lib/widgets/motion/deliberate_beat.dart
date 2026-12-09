import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Shows [loader] for at least [minimum], then [builder] once [ready].
///
/// Used where a loading animation is a deliberate moment rather than a
/// wait, such as the stepping stones when the quiz starts and the
/// shuffling cards before the matches. Content from the app's own files
/// loads in milliseconds, so without this those animations would never be
/// seen.
///
/// - If the content isn't [ready] when the beat ends, the loader stays
///   until it is: the beat is a minimum, never a cap.
/// - With the phone's "Remove animations" setting on there is no beat:
///   people who turn motion off usually want speed, and a still picture
///   held on purpose would only slow them down.
class DeliberateBeat extends StatefulWidget {
  const DeliberateBeat({
    super.key,
    required this.minimum,
    required this.ready,
    required this.loader,
    required this.builder,
  });

  final Duration minimum;
  final bool ready;
  final WidgetBuilder loader;
  final WidgetBuilder builder;

  @override
  State<DeliberateBeat> createState() => _DeliberateBeatState();
}

class _DeliberateBeatState extends State<DeliberateBeat> {
  Timer? _timer;
  late bool _beatDone = widget.minimum == Duration.zero;

  @override
  void initState() {
    super.initState();
    if (!_beatDone) _timer = Timer(widget.minimum, _endBeat);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Read here, not in initState: MediaQuery is an inherited widget.
    if (!_beatDone && MediaQuery.maybeDisableAnimationsOf(context) == true) {
      _timer?.cancel();
      _beatDone = true;
    }
  }

  void _endBeat() {
    if (mounted) setState(() => _beatDone = true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _beatDone && widget.ready
      ? widget.builder(context)
      : widget.loader(context);
}
