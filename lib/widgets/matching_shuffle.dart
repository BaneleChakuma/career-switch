import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'motion/keyframes.dart';
import 'motion/looping_motion.dart';
import 'stepping_stones_loader.dart';

/// "Finding your matches" from the state animations canvas (#196): three
/// cards shuffle and settle with the best fit on top.
///
/// The cards carry no role names: while this shows, the matches aren't
/// known yet, and a name here would read as a result. [label] shows under
/// the cards and screen readers announce it.
class MatchingShuffle extends StatelessWidget {
  const MatchingShuffle({
    super.key,
    required this.label,
    this.message,
    this.delay = SteppingStonesLoader.defaultDelay,
    this.animate,
  });

  /// One shuffle.
  static const Duration cycle = Duration(milliseconds: 3600);

  final String label;

  /// An optional second line under [label].
  final String? message;

  final Duration delay;

  /// Overrides the phone's "Remove animations" setting (the gallery uses
  /// this).
  final bool? animate;

  static const Size _stage = Size(220, 190);

  /// Each card's moves, back to front: the front card is the best fit.
  static const List<List<Keyframe>> _moves = [
    [
      Keyframe(0, dy: 48, scale: 0.96),
      Keyframe(0.25, dy: -30, degrees: 3),
      Keyframe(0.5, dy: 48, scale: 0.96),
      Keyframe(1, dy: 48, scale: 0.96),
    ],
    [
      Keyframe(0, dy: 24),
      Keyframe(0.25, dx: 70, dy: 14, degrees: 12),
      Keyframe(0.5),
      Keyframe(0.75, dy: 24),
      Keyframe(1, dy: 24),
    ],
    [
      Keyframe(0),
      Keyframe(0.25, dx: -70, dy: 10, degrees: -12),
      Keyframe(0.5, dy: 40),
      Keyframe(0.75),
      Keyframe(1),
    ],
  ];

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
            SizedBox.fromSize(
              size: _stage,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final (i, moves) in _moves.indexed)
                    _moved(
                      poseAt(moves, still ? 0 : t),
                      _ShuffleCard(best: i == _moves.length - 1),
                    ),
                ],
              ),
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

  Widget _moved(Keyframe pose, Widget card) {
    return Transform.translate(
      offset: Offset(pose.dx, pose.dy),
      child: Transform.rotate(
        angle: pose.degrees * math.pi / 180,
        child: Transform.scale(scale: pose.scale, child: card),
      ),
    );
  }
}

/// A role card with grey bars where the words will be.
class _ShuffleCard extends StatelessWidget {
  const _ShuffleCard({required this.best});

  /// The front card: amber outline and badge, like "Best fit".
  final bool best;

  static const Size _size = Size(220, 136);
  static const Size _badge = Size(76, 22);
  static const double _titleHeight = 18;
  static const double _lineHeight = 12;
  static const double _shadowBlur = 24;
  static const Offset _shadowOffset = Offset(0, 8);

  @override
  Widget build(BuildContext context) {
    final bar = BorderRadius.circular(AppSpacing.progressRadius);

    return Container(
      width: _size.width,
      height: _size.height,
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(
          color: best ? AppColors.amber : AppColors.line,
          width: best ? AppSpacing.borderWidthSelected : AppSpacing.borderWidth,
        ),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: _shadowBlur,
            offset: _shadowOffset,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: _badge.width,
            height: _badge.height,
            decoration: BoxDecoration(
              color: best ? AppColors.amberLight : AppColors.soft,
              borderRadius: BorderRadius.circular(_badge.height / 2),
            ),
          ),
          const SizedBox(height: AppSpacing.gapSmall),
          FractionallySizedBox(
            widthFactor: 0.7,
            child: Container(
              height: _titleHeight,
              decoration: BoxDecoration(
                color: AppColors.soft,
                borderRadius: bar,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.gapTiny),
          FractionallySizedBox(
            widthFactor: 0.9,
            child: Container(
              height: _lineHeight,
              decoration: BoxDecoration(
                color: AppColors.soft,
                borderRadius: bar,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
