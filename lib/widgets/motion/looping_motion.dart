import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

/// Builds one frame of a looping illustration at [t] (0 to 1 through a
/// loop). [still] is true when it should show its resting frame.
typedef LoopFrameBuilder = Widget Function(
  BuildContext context,
  double t,
  bool still,
);

/// Drives the looping illustrations for loading and offline states (#196).
///
/// - Waits [delay] before showing anything, so a load that finishes fast
///   never flashes a loader.
/// - Plays [loops] times, then rests on the still frame. A wait that long
///   gains nothing from more motion, it saves battery, and tests settle.
/// - Stands still when the phone's "Remove animations" setting is on, or
///   when [animate] is false.
class LoopingMotion extends StatefulWidget {
  const LoopingMotion({
    super.key,
    required this.cycle,
    required this.builder,
    this.loops = defaultLoops,
    this.delay = Duration.zero,
    this.animate,
    this.onLoopDone,
  });

  /// How many times a loop plays before it rests.
  static const int defaultLoops = 6;

  /// How long one loop takes.
  final Duration cycle;

  final LoopFrameBuilder builder;
  final int loops;
  final Duration delay;

  /// Overrides the phone's setting: true always moves, false never does.
  final bool? animate;

  /// Called each time a loop plays to its end, so a screen can wait for
  /// one whole loop (the shuffle before the matches).
  final VoidCallback? onLoopDone;

  @override
  State<LoopingMotion> createState() => _LoopingMotionState();
}

class _LoopingMotionState extends State<LoopingMotion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _delay;
  bool _visible = false;
  int _played = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.cycle);
    _controller.addStatusListener(_onStatus);
    if (widget.delay == Duration.zero) {
      _visible = true;
    } else {
      _delay = Timer(widget.delay, _reveal);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(LoopingMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.duration = widget.cycle;
    _sync();
  }

  bool get _moves => widget.animate ?? !MediaQuery.disableAnimationsOf(context);

  bool get _still => !_moves || _played >= widget.loops;

  void _reveal() {
    if (!mounted) return;
    setState(() => _visible = true);
    _sync();
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _played++;
    widget.onLoopDone?.call();
    if (_played < widget.loops) {
      _controller.forward(from: 0);
    } else if (mounted) {
      setState(() {});
    }
  }

  /// Starts or stops the loop to match the setting and the delay.
  void _sync() {
    if (_visible && !_still) {
      if (!_controller.isAnimating) _controller.forward();
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _delay?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = _still;

    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: AppDurations.short,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => widget.builder(
          context,
          still ? 0 : _controller.value,
          still,
        ),
      ),
    );
  }
}
