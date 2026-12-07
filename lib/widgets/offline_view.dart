import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_buttons.dart';
import 'motion/keyframes.dart';
import 'motion/looping_motion.dart';

/// "No network B" from the state animations canvas (#196): a paper plane
/// tries to take off and lands again, with a title, a message and a retry
/// button.
///
/// A plain column, so the screen that uses it decides how it scrolls (put
/// it in a scroll view, so it fits at 200% text).
class OfflineView extends StatelessWidget {
  const OfflineView({
    super.key,
    required this.title,
    required this.message,
    required this.retryLabel,
    required this.onRetry,
    this.animate,
  });

  /// One hop and landing.
  static const Duration cycle = Duration(milliseconds: 3000);

  final String title;
  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  /// Overrides the phone's "Remove animations" setting (the gallery uses
  /// this).
  final bool? animate;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: LoopingMotion(
            cycle: cycle,
            animate: animate,
            builder: (context, t, still) => CustomPaint(
              size: _PlanePainter.size,
              painter: _PlanePainter(t: t, still: still),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.screenPadding),
        Semantics(
          header: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: AppSpacing.gapTiny),
        Text(
          message,
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.screenPadding),
        SecondaryButton(label: retryLabel, onPressed: onRetry),
      ],
    );
  }
}

/// Draws the plane, its broken flight path and the ground. Coordinates come
/// from the design canvas's 240 x 150 drawing.
class _PlanePainter extends CustomPainter {
  const _PlanePainter({required this.t, required this.still});

  static const Size size = Size(240, 150);

  /// The plane turns around its tail.
  static const Offset _pivot = Offset(70, 104);

  /// Up, a wobble, a nose-down landing, a pause, then back to the start.
  static const List<Keyframe> _hop = [
    Keyframe(0),
    Keyframe(0.3, dx: 34, dy: -26, degrees: -14),
    Keyframe(0.5, dx: 52, dy: -10, degrees: 10),
    Keyframe(0.62, dx: 58, dy: 4, degrees: 18),
    Keyframe(0.72, dx: 58),
    Keyframe(0.9),
    Keyframe(1),
  ];

  static const double _lineWidth = 3;
  static const double _groundWidth = 4;
  static const double _dash = 6;
  static const double _dashGap = 16;

  final double t;
  final bool still;

  @override
  void paint(Canvas canvas, Size size) {
    _paintFlightPath(canvas);
    final ground = Paint()
      ..color = AppColors.line
      ..strokeWidth = _groundWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(20, 128), const Offset(220, 128), ground);
    _paintPlane(canvas, still ? _hop.first : poseAt(_hop, t));
  }

  /// The path the plane wants to fly, ending in a cross: it can't get
  /// through. Fades in and out mid-hop; hidden when still.
  void _paintFlightPath(Canvas canvas) {
    final rise = progressIn(t, 0.2, 0.4);
    final show = still ? 0.0 : rise - progressIn(t, 0.6, 0.8);
    if (show <= 0) return;
    final paint = Paint()
      ..color = AppColors.tealPale.withValues(alpha: show)
      ..strokeWidth = _lineWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final path = Path();
    path.moveTo(80, 100);
    path.cubicTo(110, 70, 140, 70, 170, 40);
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += _dashGap) {
        canvas.drawPath(metric.extractPath(d, d + _dash), paint);
      }
    }
    final cross = Paint()
      ..color = AppColors.muted.withValues(alpha: show)
      ..strokeWidth = _lineWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(170, 40), const Offset(178, 34), cross);
    canvas.drawLine(const Offset(178, 40), const Offset(170, 34), cross);
  }

  void _paintPlane(Canvas canvas, Keyframe pose) {
    canvas.save();
    canvas.translate(_pivot.dx + pose.dx, _pivot.dy + pose.dy);
    canvas.rotate(pose.degrees * math.pi / 180);
    canvas.translate(-_pivot.dx, -_pivot.dy);
    final wing = Path()
      ..moveTo(40, 104)
      ..lineTo(104, 82)
      ..lineTo(72, 118)
      ..close();
    final fold = Path()
      ..moveTo(72, 118)
      ..lineTo(104, 82)
      ..lineTo(76, 104)
      ..close();
    canvas.drawPath(wing, Paint()..color = AppColors.teal);
    canvas.drawPath(fold, Paint()..color = AppColors.tealDark);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PlanePainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.still != still;
}
