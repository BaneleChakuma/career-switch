import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_card.dart';
import '../auth/domain/account.dart';
import '../auth/presentation/auth_session.dart';
import '../matching/presentation/chosen_role_session.dart';
import '../quiz/presentation/quiz_session.dart';

/// Profile (#119, prototype: Profile.dc.html): who's signed in, how, their
/// target role, Retake the quiz, the privacy policy and Log out.
///
/// Signed out, it offers Create account and Log in in place of the
/// account card, so the tab is never a dead end.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const String title = 'Profile';
  static const String signedInWith = 'Signed in with';
  static const String targetRole = 'Target role';

  /// Before "Start this plan" has been tapped on a role (#23).
  static const String noRoleYet = 'Not chosen yet';
  static const String retakeLabel = 'Retake the quiz';
  static const String retakeAction = 'Start';
  static const String privacyLabel = 'Privacy policy';
  static const String logOutLabel = 'Log out';
  static const String guestTitle = 'You\'re not signed in';
  static const String guestBody =
      'Create a free account so your matches and weekly plan are waiting '
      'for you on any phone.';
  static const String createAccountLabel = 'Create account';
  static const String logInLabel = 'Log in';

  static const String logOutTitle = 'Log out?';
  static const String logOutBody =
      'Your unfinished quiz and region on this phone will be cleared. '
      'Your account stays, and you can log in again at any time.';
  static const String cancelLabel = 'Cancel';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final account = AuthScope.of(context).account;
    final roleName = _chosenRoleName(context);

    return SafeArea(
      // A ListView scrolls, so nothing overflows at 200% text.
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        children: [
          Semantics(
            header: true,
            child: Text(title, style: textTheme.headlineMedium),
          ),
          const SizedBox(height: AppSpacing.screenPadding),
          if (account != null)
            _AccountCard(account: account)
          else
            const _GuestCard(),
          const SizedBox(height: AppSpacing.gap),
          _SettingsList(
            rows: [
              if (account != null) ...[
                _Row(label: signedInWith, value: account.signInMethodsLabel),
                _Row(label: targetRole, value: roleName ?? noRoleYet),
              ],
              _Row(
                label: retakeLabel,
                action: retakeAction,
                onTap: () => _retake(context),
              ),
              _Row(
                label: privacyLabel,
                action: 'Open',
                onTap: () => context.push(Routes.privacy),
              ),
            ],
          ),
          if (account != null) ...[
            const SizedBox(height: AppSpacing.screenPadding),
            SecondaryButton(
              label: logOutLabel,
              danger: true,
              onPressed: () => _logOut(context),
            ),
          ],
        ],
      ),
    );
  }
}

/// Starts a fresh quiz. The last results stay for Top matches until the
/// new quiz is finished (see `QuizSession.retake`).
void _retake(BuildContext context) {
  QuizScope.of(context).retake();
  context.push(Routes.quiz(1));
}

Future<void> _logOut(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text(ProfileScreen.logOutTitle),
      content: const Text(ProfileScreen.logOutBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(ProfileScreen.cancelLabel),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: AppColors.danger),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text(ProfileScreen.logOutLabel),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  final auth = AuthScope.read(context);
  final router = GoRouter.of(context);
  await auth.signOut();
  router.go(Routes.welcome);
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.account});

  final Account account;

  // The prototype's 52px avatar circle.
  static const double avatarSize = AppSpacing.buttonHeight;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: avatarSize,
              height: avatarSize,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.tealLight,
                shape: BoxShape.circle,
              ),
              child: Text(
                account.initials,
                style: textTheme.titleMedium?.copyWith(color: AppColors.teal),
                textScaler: TextScaler.noScaling,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.gapSmall),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(account.displayName, style: textTheme.titleMedium),
                Text(account.email, style: textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GuestCard extends StatelessWidget {
  const _GuestCard();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(ProfileScreen.guestTitle, style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.gapTiny),
          Text(ProfileScreen.guestBody, style: textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.gap),
          PrimaryButton(
            label: ProfileScreen.createAccountLabel,
            onPressed: () => context.push(Routes.signUp),
          ),
          const SizedBox(height: AppSpacing.gapTiny),
          AppTextButton(
            label: ProfileScreen.logInLabel,
            onPressed: () => context.push(Routes.signIn),
          ),
        ],
      ),
    );
  }
}

/// The bordered list of rows, with a line between each.
class _SettingsList extends StatelessWidget {
  const _SettingsList({required this.rows});

  final List<_Row> rows;

  @override
  Widget build(BuildContext context) {
    // Material draws the border over its content, so the rows' tap
    // highlight and background can't paint over the rounded corners.
    return Material(
      color: AppColors.background,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        side: const BorderSide(
          color: AppColors.line,
          width: AppSpacing.secondaryBorderWidth,
        ),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              const Divider(
                height: AppSpacing.borderWidth,
                thickness: AppSpacing.borderWidth,
                color: AppColors.soft,
              ),
            rows[i],
          ],
        ],
      ),
    );
  }
}

/// A label with either a grey [value] or a teal [action] on the right.
class _Row extends StatelessWidget {
  const _Row({required this.label, this.value, this.action, this.onTap});

  final String label;
  final String? value;
  final String? action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final trailing = action ?? value;

    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        // Wrap, so at large text the value moves under the label instead
        // of squeezing it. Full width, or the Wrap shrinks to its content
        // and spaceBetween has nothing to spread.
        child: SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.gapSmall,
            children: [
              Text(label, style: textTheme.bodyLarge),
              if (trailing != null)
                Text(
                  trailing,
                  style: action != null
                      ? textTheme.labelLarge?.copyWith(color: AppColors.teal)
                      : textTheme.bodyMedium,
                ),
            ],
          ),
        ),
      ),
    );

    if (onTap == null) return MergeSemantics(child: row);
    return Semantics(
      button: true,
      // TalkBack reads "Retake the quiz, button" rather than "…, Start".
      excludeSemantics: true,
      label: label,
      child: InkWell(onTap: onTap, child: row),
    );
  }
}

/// The chosen role's name, from the quiz content, or null if none was
/// chosen (or the quiz hasn't loaded, or the role is no longer offered).
String? _chosenRoleName(BuildContext context) {
  final roleId = ChosenRoleScope.of(context).roleId;
  final roles = QuizScope.of(context).quiz?.roles;
  if (roleId == null || roles == null) return null;
  for (final role in roles) {
    if (role.id == roleId) return role.name;
  }
  return null;
}
