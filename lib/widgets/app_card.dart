import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// A bordered content card, matching the `Card` frames in Figma
/// (for example the role cards on "04 Top matches").
///
/// Set [highlight] for the teal variant used for the top match. Pass
/// [onTap] to make the whole card tappable.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.highlight = false,
    this.onTap,
  });

  final Widget child;
  final bool highlight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(AppSpacing.cardRadius);

    Widget card = Ink(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: BoxDecoration(
        color: highlight ? AppColors.tealLight : AppColors.background,
        borderRadius: borderRadius,
        border: Border.all(
          color: highlight ? AppColors.teal : AppColors.line,
          width: highlight
              ? AppSpacing.borderWidthSelected
              : AppSpacing.borderWidth,
        ),
      ),
      child: SizedBox(width: double.infinity, child: child),
    );

    if (onTap != null) {
      card = Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: card,
        ),
      );
    }

    return Material(color: Colors.transparent, child: card);
  }
}
