import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Full-width teal button, matching `Button/Primary` in Figma.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;

  /// Pass null to disable the button.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.teal,
          foregroundColor: AppColors.onTeal,
          disabledBackgroundColor: AppColors.line,
          disabledForegroundColor: AppColors.muted,
          // A minimum height (not a fixed one) lets the label wrap onto a
          // second line at large text sizes instead of being clipped.
          minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.gap,
            vertical: AppSpacing.gapSmall,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
          ),
          textStyle: Theme.of(context).textTheme.labelLarge,
        ),
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}

/// Full-width outlined button, matching `Button/Secondary` in Figma.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.danger = false,
    this.leading,
  });

  /// Red text and border, for actions like Log out.
  final bool danger;

  /// A mark before the label, such as Google's "G" (#22).
  final Widget? leading;

  final String label;

  /// Pass null to disable the button.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.background,
          foregroundColor: danger ? AppColors.danger : AppColors.teal,
          disabledForegroundColor: AppColors.muted,
          minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.gap,
            vertical: AppSpacing.gapSmall,
          ),
          side: BorderSide(
            color: !enabled
                ? AppColors.line
                : danger
                    ? AppColors.dangerLine
                    : AppColors.teal,
            width: AppSpacing.secondaryBorderWidth,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
          ),
          textStyle: Theme.of(context).textTheme.labelLarge,
        ),
        child: leading == null
            ? Text(label, textAlign: TextAlign.center)
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  leading!,
                  const SizedBox(width: AppSpacing.gapSmall),
                  Flexible(child: Text(label, textAlign: TextAlign.center)),
                ],
              ),
      ),
    );
  }
}

/// Teal text button for a lighter action next to the main ones, like the
/// prototype's "Retake the quiz" link. At least 48dp tall.
///
/// Full width by default. Pass `fullWidth: false` to sit inline after a
/// line of text, as in "New here? Take the quiz".
class AppTextButton extends StatelessWidget {
  const AppTextButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.fullWidth = true,
  });

  final String label;
  final bool fullWidth;

  /// Pass null to disable the button.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: fullWidth ? double.infinity : null,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.teal,
          minimumSize: fullWidth
              ? const Size.fromHeight(AppSpacing.minTouchTarget)
              : const Size.square(AppSpacing.minTouchTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.gap,
            vertical: AppSpacing.gapTiny,
          ),
          textStyle: Theme.of(context).textTheme.labelLarge,
        ),
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}
