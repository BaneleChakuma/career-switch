import 'package:material_ui/material_ui.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/offline_view.dart';
import 'connection_session.dart';

/// Covers the whole app with the paper plane (#196) while the phone has
/// no Wi-Fi or mobile data, with "Try again". It goes away by itself when
/// the connection returns.
///
/// Banele chose a full-screen cover over a banner (9 Dec 2026), so the
/// quiz pauses offline too. Whatever is underneath stays in the tree,
/// just hidden, so quiz answers and anything typed into a form are kept.
class OnlineGate extends StatelessWidget {
  const OnlineGate({super.key, required this.child});

  final Widget child;

  static const String title = "You're offline";
  static const String message =
      'Career Switch needs the internet. Turn on Wi-Fi or mobile data, '
      'then try again. Your answers are kept.';
  static const String retryLabel = 'Try again';

  @override
  Widget build(BuildContext context) {
    final offline = ConnectionScope.of(context).isOffline;

    // Fills the screen: a hidden child takes no space, and without this
    // the gate would shrink to nothing and "Try again" couldn't be tapped.
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(offstage: offline, child: child),
        if (offline)
          // Above the app's own screens, so it brings its own surface.
          Material(
            color: AppColors.background,
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.screenPadding),
                  // Centred when it fits, scrolls at 200% text.
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight:
                          constraints.maxHeight - AppSpacing.screenPadding * 2,
                    ),
                    child: Center(
                      child: OfflineView(
                        title: title,
                        message: message,
                        retryLabel: retryLabel,
                        onRetry: () => ConnectionScope.read(context).retry(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
