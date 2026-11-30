import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// A tappable quiz answer, matching the `Option` component in Figma
/// (variants `Selected=No` and `Selected=Yes`).
class AnswerOption extends StatelessWidget {
  const AnswerOption({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  /// Indicator circles exported from the Figma `Option` component.
  static const String selectedIcon = 'assets/icons/option_selected.svg';
  static const String unselectedIcon = 'assets/icons/option_unselected.svg';

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(AppSpacing.radius);

    return Semantics(
      button: true,
      selected: selected,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppSpacing.minTouchTarget,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: borderRadius,
            child: AnimatedContainer(
              duration: AppDurations.short,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.optionPaddingH,
                vertical: AppSpacing.optionPaddingV,
              ),
              decoration: BoxDecoration(
                color: selected ? AppColors.tealLight : AppColors.background,
                borderRadius: borderRadius,
                border: Border.all(
                  color: selected ? AppColors.teal : AppColors.line,
                  width: selected
                      ? AppSpacing.borderWidthSelected
                      : AppSpacing.borderWidth,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.gapSmall),
                  ExcludeSemantics(
                    child: SvgPicture.asset(
                      selected ? selectedIcon : unselectedIcon,
                      width: AppSpacing.optionIndicatorSize,
                      height: AppSpacing.optionIndicatorSize,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
