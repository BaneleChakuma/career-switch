import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../router/routes.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/labelled_field.dart';
import '../domain/auth_failure.dart';
import 'auth_session.dart';

/// "Continue with Google" and the "or with email" divider, for the top of
/// Log in and Sign up (prototype: Login.dc.html, #22). Shows nothing when
/// this build can't offer Google, so there's never a button that fails.
class GoogleSignInSection extends StatefulWidget {
  const GoogleSignInSection({super.key, this.enabled = true});

  /// False while the email form below is busy.
  final bool enabled;

  static const String label = 'Continue with Google';
  static const String orWithEmail = 'or with email';

  @override
  State<GoogleSignInSection> createState() => _GoogleSignInSectionState();
}

class _GoogleSignInSectionState extends State<GoogleSignInSection> {
  bool _busy = false;
  String? _error;

  Future<void> _signIn() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final signedIn = await AuthScope.read(context).signInWithGoogle();
      if (!mounted) return;
      if (signedIn) {
        context.go(Routes.home);
        return;
      }
      // Cancelled: stay here, with no error.
      setState(() => _busy = false);
    } on AuthFailureException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.failure.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!AuthScope.of(context).canSignInWithGoogle) {
      return const SizedBox.shrink();
    }
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SecondaryButton(
          label: _busy ? 'Opening Google…' : GoogleSignInSection.label,
          leading: const _GoogleMark(),
          onPressed: _busy || !widget.enabled ? null : _signIn,
        ),
        if (_error != null) ...[
          const SizedBox(height: AppSpacing.gapSmall),
          FormErrorText(_error!),
        ],
        const SizedBox(height: AppSpacing.screenPadding),
        ExcludeSemantics(
          child: Row(
            children: [
              const Expanded(child: Divider(color: AppColors.line)),
              // Flexible, so at large text the words wrap instead of
              // pushing past the screen edge.
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.gapSmall,
                  ),
                  child: Text(
                    GoogleSignInSection.orWithEmail,
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall,
                  ),
                ),
              ),
              const Expanded(child: Divider(color: AppColors.line)),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.screenPadding),
      ],
    );
  }
}

/// The prototype's "G" in a ring. Swap for Google's official mark before
/// the Play release (Google's branding rules); see the #22 PR.
class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: AppSpacing.buttonMarkSize,
        height: AppSpacing.buttonMarkSize,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: AppColors.ink,
            width: AppSpacing.secondaryBorderWidth,
          ),
        ),
        child: Text(
          'G',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w700,
              ),
        ),
      ),
    );
  }
}
