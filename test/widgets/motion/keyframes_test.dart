import 'package:career_switch/widgets/motion/keyframes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const frames = [
    Keyframe(0),
    Keyframe(0.5, dx: 10, dy: -20, degrees: 90, scale: 2),
    Keyframe(1),
  ];

  test('holds the first and last poses outside the loop', () {
    expect(poseAt(frames, -1).dx, 0);
    expect(poseAt(frames, 2).scale, 1);
  });

  test('lands exactly on each keyframe', () {
    final pose = poseAt(frames, 0.5);
    expect(pose.dx, 10);
    expect(pose.dy, -20);
    expect(pose.degrees, 90);
    expect(pose.scale, 2);
  });

  test('halfway between two keyframes is halfway there', () {
    expect(poseAt(frames, 0.25).dx, closeTo(5, 1e-9));
    expect(poseAt(frames, 0.75).scale, closeTo(1.5, 1e-9));
  });

  test('eases in: early in a step it has moved less than its share', () {
    // 20% of the way through the first step in time...
    expect(poseAt(frames, 0.1).dx, lessThan(2));
  });

  test('easeInOut starts at 0, ends at 1 and clamps', () {
    expect(easeInOut(0), 0);
    expect(easeInOut(1), 1);
    expect(easeInOut(-3), 0);
    expect(easeInOut(3), 1);
  });

  test('progressIn clamps to its window', () {
    expect(progressIn(0.1, 0.2, 0.4), 0);
    expect(progressIn(0.3, 0.2, 0.4), closeTo(0.5, 1e-9));
    expect(progressIn(0.9, 0.2, 0.4), 1);
  });
}
