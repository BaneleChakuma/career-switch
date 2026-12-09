import 'package:material_ui/material_ui.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/offline_view.dart';
import 'connection_session.dart';

/// Wraps a screen body that needs the internet (logging in, signing up).
///
/// With no Wi-Fi or mobile data it shows the paper plane (#196) instead,
/// with "Try again", and swaps back by itself when the connection
/// returns. Whatever was typed into the form is kept, because the form
/// stays in the tree, just hidden.
///
/// The quiz and the matches work offline, so they don't use this.
class OnlineGate extends StatelessWidget {
  const OnlineGate({super.key, required this.child});

  final Widget child;

  static const String title = "You're offline";
  static const String message =
      'This needs the internet. Turn on Wi-Fi or mobile data, then try '
      'again. The quiz still works offline.';
  static const String retryLabel = 'Try again';

  @override
  Widget build(BuildContext context) {
    final offline = ConnectionScope.of(context).isOffline;

    // Fills the body: a hidden form takes no space, and without this the
    // gate would shrink to nothing and "Try again" couldn't be tapped.
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(offstage: offline, child: child),
        if (offline)
          Positioned.fill(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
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
      ],
    );
  }
}
