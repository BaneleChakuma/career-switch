import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// A rounded 8dp progress track, matching the `Progress` frames in Figma
/// (quiz steps, weekly hours and project progress).
///
/// [value] runs from 0 to 1 and is clamped. If [label] is given (for example
/// "Question 1 of 8") it is shown under the bar and read by screen readers;
/// otherwise screen readers hear a percentage.
class ProgressBar extends StatelessWidget {
  const ProgressBar({super.key, required this.value, this.label});

  final double value;
  final String? label;

  /// The value a screen reader announces, such as "40%".
  static String percentText(double value) =>
      '${(value.clamp(0.0, 1.0) * 100).round()}%';

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    final radius = BorderRadius.circular(AppSpacing.progressRadius);

    return Semantics(
      label: label,
      value: percentText(clamped),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: radius,
            child: Container(
              height: AppSpacing.progressHeight,
              color: AppColors.line,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: clamped,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.teal,
                    borderRadius: radius,
                  ),
                ),
              ),
            ),
          ),
          if (label != null) ...[
            const SizedBox(height: AppSpacing.gapTiny),
            Text(label!, style: Theme.of(context).textTheme.labelSmall),
          ],
        ],
      ),
    );
  }
}
