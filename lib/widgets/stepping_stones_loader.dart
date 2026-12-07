import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'motion/keyframes.dart';
import 'motion/looping_motion.dart';

/// "Loading B" from the state animations canvas (#196): stepping stones
/// light up one by one towards a flag, like a path into a new career.
///
/// [label] says what is loading ("Loading the quiz"). It shows under the
/// stones and screen readers announce it. Nothing shows for the first
/// [delay], so a fast load never flashes a loader.
class SteppingStonesLoader extends StatelessWidget {
  const SteppingStonesLoader({
    super.key,
    required this.label,
    this.message,
    this.delay = defaultDelay,
    this.animate,
  });

  /// A load shorter than this never shows the loader.
  static const Duration defaultDelay = Duration(milliseconds: 300);

  /// One walk along the stones.
  static const Duration cycle = Duration(milliseconds: 3200);

  final String label;

  /// An optional second line under [label].
  final String? message;

  final Duration delay;

  /// Overrides the phone's "Remove animations" setting (the gallery uses
  /// this).
  final bool? animate;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final spoken = message == null ? label : '$label. $message';

    return Semantics(
      liveRegion: true,
      label: spoken,
      excludeSemantics: true,
      child: LoopingMotion(
        cycle: cycle,
        delay: delay,
        animate: animate,
        builder: (context, t, still) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomPaint(
              size: _StonesPainter.size,
              painter: _StonesPainter(t: t, still: still),
            ),
            const SizedBox(height: AppSpacing.screenPadding),
            Text(
              label,
              textAlign: TextAlign.center,
              style: textTheme.titleMedium,
            ),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.gapTiny),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Draws the stones, the dotted trail and the flag. Coordinates come from
/// the design canvas's 280 x 150 drawing.
class _StonesPainter extends CustomPainter {
  const _StonesPainter({required this.t, required this.still});

  static const Size size = Size(280, 150);

  static const List<Offset> _stones = [
    Offset(34, 128),
    Offset(94, 112),
    Offset(150, 92),
    Offset(206, 72),
  ];
  static const double _stoneWidth = 36;
  static const double _stoneHeight = 18;
  static const double _hop = 6;

  // Timing, as parts of one loop: each stone lights up in turn, the flag
  // pops up after the last, then everything fades back for the next loop.
  static const double _stagger = 0.14;
  static const double _lightUp = 0.08;
  static const double _flagFrom = 0.55;
  static const double _flagUp = 0.12;
  static const double _fadeFrom = 0.85;

  static const Offset _flagFoot = Offset(236, 62);
  static const double _poleHeight = 40;
  static const double _poleWidth = 4;
  static const double _trailWidth = 3;
  static const double _dash = 4;
  static const double _dashGap = 12;

  final double t;
  final bool still;

  @override
  void paint(Canvas canvas, Size size) {
    final fade = still ? 1.0 : 1 - progressIn(t, _fadeFrom, 1);
    _paintTrail(canvas);
    for (var i = 0; i < _stones.length; i++) {
      final start = i * _stagger;
      final lit = still ? 1.0 : progressIn(t, start, start + _lightUp);
      final hop = still ? 0.0 : math.sin(math.pi * lit) * _hop;
      final color = Color.lerp(AppColors.line, AppColors.teal, lit * fade)!;
      canvas.drawOval(
        Rect.fromCenter(
          center: _stones[i].translate(0, -hop),
          width: _stoneWidth,
          height: _stoneHeight,
        ),
        Paint()..color = color,
      );
    }
    _paintFlag(canvas, fade);
  }

  void _paintTrail(Canvas canvas) {
    final path = Path()
      ..moveTo(30, 128)
      ..cubicTo(80, 128, 90, 96, 130, 96)
      ..cubicTo(170, 96, 180, 64, 236, 60);
    final paint = Paint()
      ..color = AppColors.tealPale
      ..strokeWidth = _trailWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    // The dashes creep forward, towards the flag.
    final shift = still ? 0.0 : t * _dashGap * 3;
    for (final metric in path.computeMetrics()) {
      for (var d = shift % _dashGap; d < metric.length; d += _dashGap) {
        canvas.drawPath(metric.extractPath(d, d + _dash), paint);
      }
    }
  }

  void _paintFlag(Canvas canvas, double fade) {
    final rise = progressIn(t, _flagFrom, _flagFrom + _flagUp);
    final grow = still ? 1.0 : Curves.easeOutBack.transform(rise) * fade;
    if (grow <= 0) return;
    canvas.save();
    canvas.translate(_flagFoot.dx, _flagFoot.dy);
    canvas.scale(grow);
    final pole = Paint()
      ..color = AppColors.ink
      ..strokeWidth = _poleWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset.zero, const Offset(0, -_poleHeight), pole);
    final flag = Path()
      ..moveTo(2, -_poleHeight)
      ..lineTo(26, -32)
      ..lineTo(2, -22)
      ..close();
    canvas.drawPath(flag, Paint()..color = AppColors.amber);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StonesPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.still != still;
}
