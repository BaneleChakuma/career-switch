import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../router/routes.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/app_buttons.dart';
import '../domain/consent.dart';
import '../domain/privacy_content.dart';
import 'consent_session.dart';

/// Asks about [purpose] if it hasn't been decided under the current policy,
/// and records the answer.
///
/// Returns true if the person agrees (now or before). Closing the sheet
/// without choosing (Back, or tapping outside) decides nothing and returns
/// false, so they are asked again next time.
///
/// [askAgainIfDeclined] is for questions tied to a button the person
/// taps on purpose ("Start this plan"): an earlier "Not now" must not
/// block that button for good.
Future<bool> askConsent(
  BuildContext context,
  ConsentPurpose purpose, {
  bool askAgainIfDeclined = false,
}) async {
  final session = ConsentScope.maybeOf(context);
  final content = session?.content;
  if (session == null || content == null) return false;
  if (session.allows(purpose)) return true;
  if (!session.needsAsking(purpose) && !askAgainIfDeclined) return false;

  final copy = switch (purpose) {
    ConsentPurpose.analytics => content.analyticsSheet,
    ConsentPurpose.saveData => content.saveSheet,
  };
  final granted = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (context) =>
        ConsentSheet(copy: copy, privacyLink: content.privacyLink),
  );
  if (granted == null) return false;
  await session.decide(purpose, granted: granted);
  return granted;
}

/// One consent question. The two answers are equal-sized buttons, so "no"
/// is as easy as "yes".
class ConsentSheet extends StatelessWidget {
  const ConsentSheet({
    super.key,
    required this.copy,
    required this.privacyLink,
  });

  final ConsentSheetCopy copy;
  final String privacyLink;

  static const Key acceptKey = Key('consent-accept');
  static const Key declineKey = Key('consent-decline');

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final note = copy.note;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        0,
        AppSpacing.screenPadding,
        AppSpacing.screenPadding,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(copy.title, style: textTheme.headlineSmall),
          ),
          const SizedBox(height: AppSpacing.gapSmall),
          Text(copy.body, style: textTheme.bodyLarge),
          const SizedBox(height: AppSpacing.gapTiny),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.teal,
                padding: EdgeInsets.zero,
                minimumSize: const Size(
                  AppSpacing.minTouchTarget,
                  AppSpacing.minTouchTarget,
                ),
                textStyle: textTheme.labelMedium,
              ),
              onPressed: () => context.push(Routes.privacy),
              child: Text(privacyLink),
            ),
          ),
          const SizedBox(height: AppSpacing.gapSmall),
          PrimaryButton(
            key: acceptKey,
            label: copy.accept,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: AppSpacing.gapSmall),
          SecondaryButton(
            key: declineKey,
            label: copy.decline,
            onPressed: () => Navigator.of(context).pop(false),
          ),
          if (note != null) ...[
            const SizedBox(height: AppSpacing.gapSmall),
            Text(note, style: textTheme.bodySmall, textAlign: TextAlign.center),
          ],
        ],
      ),
    );
  }
}
