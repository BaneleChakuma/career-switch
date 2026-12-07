// Poses for the looping illustrations (#196), eased between keyframes.
// Pure Dart, so the motion maths is unit tested without Flutter.

/// Where a shape sits at moment [at] of a loop (0 is the start, 1 the end).
///
/// [dx] and [dy] are offsets in logical pixels, [degrees] a clockwise turn
/// and [scale] a size multiplier.
class Keyframe {
  const Keyframe(
    this.at, {
    this.dx = 0,
    this.dy = 0,
    this.degrees = 0,
    this.scale = 1,
  });

  final double at;
  final double dx;
  final double dy;
  final double degrees;
  final double scale;
}

/// The pose at [t] (0 to 1), easing in and out between the two [frames]
/// around it. [frames] must be sorted by [Keyframe.at].
Keyframe poseAt(List<Keyframe> frames, double t) {
  if (t <= frames.first.at) return frames.first;
  for (var i = 1; i < frames.length; i++) {
    final to = frames[i];
    if (t > to.at) continue;
    final from = frames[i - 1];
    final span = to.at - from.at;
    final k = span <= 0 ? 1.0 : easeInOut((t - from.at) / span);
    return Keyframe(
      t,
      dx: _mix(from.dx, to.dx, k),
      dy: _mix(from.dy, to.dy, k),
      degrees: _mix(from.degrees, to.degrees, k),
      scale: _mix(from.scale, to.scale, k),
    );
  }
  return frames.last;
}

/// Slow, fast, slow: a quadratic ease in and out of [x] (0 to 1).
double easeInOut(double x) {
  final c = x.clamp(0.0, 1.0);
  return c < 0.5 ? 2 * c * c : 1 - 2 * (1 - c) * (1 - c);
}

/// How far [t] is through the window from [start] to [end], from 0 to 1.
double progressIn(double t, double start, double end) =>
    ((t - start) / (end - start)).clamp(0.0, 1.0);

double _mix(double a, double b, double k) => a + (b - a) * k;
