import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../theme/app_theme.dart';
import 'connection_session.dart';

/// "No network: gentle banner" from the state animations canvas: when the
/// phone loses Wi-Fi and data, a banner drops in at the top of whatever
/// screen is open. When the connection comes back it says so for a moment,
/// then slides away.
///
/// Sits above every screen (the app's builder), so it shows wherever the
/// person is, signed in or not. Tapping it hides it until the next time
/// the phone goes offline, so it never sits over a back arrow for long.
class OfflineBanner extends StatefulWidget {
  const OfflineBanner({super.key, required this.child});

  final Widget child;

  static const String offlineMessage =
      "You're offline. The quiz and your matches still work.";
  static const String backOnlineMessage = 'Back online.';
  static const String hideHint = 'Hide';

  /// How long "Back online." stays before the banner slides away.
  static const Duration backOnlineFor = Duration(seconds: 3);

  /// How long the banner takes to slide in or out.
  static const Duration slide = Duration(milliseconds: 250);

  @override
  State<OfflineBanner> createState() => _OfflineBannerState();
}

enum _Showing { nothing, offline, backOnline }

class _OfflineBannerState extends State<OfflineBanner> {
  _Showing _showing = _Showing.nothing;

  /// The last message shown, kept while the banner slides away so its
  /// words don't vanish mid-slide.
  _Showing _lastMessage = _Showing.offline;
  bool? _wasOffline;
  Timer? _hideTimer;

  /// In the tree: from the moment it shows until it has slid away, so a
  /// hidden banner isn't left off-screen for screen readers to find.
  bool _present = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final offline = ConnectionScope.of(context).isOffline;
    if (offline == _wasOffline) return;
    final first = _wasOffline == null;
    _wasOffline = offline;
    _hideTimer?.cancel();
    if (offline) {
      _show(_Showing.offline);
    } else if (!first && _showing == _Showing.offline) {
      // Only say "Back online" to someone who saw the offline banner.
      _show(_Showing.backOnline);
      _hideTimer = Timer(OfflineBanner.backOnlineFor, _hide);
    } else {
      _showing = _Showing.nothing;
    }
  }

  void _show(_Showing showing) {
    _showing = showing;
    _lastMessage = showing;
    _present = true;
  }

  void _slid() {
    if (mounted && _showing == _Showing.nothing && _present) {
      setState(() => _present = false);
    }
  }

  void _hide() {
    _hideTimer?.cancel();
    if (mounted) setState(() => _showing = _Showing.nothing);
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visible = _showing != _Showing.nothing;
    final slide = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : OfflineBanner.slide;

    return Stack(
      children: [
        widget.child,
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            ignoring: !visible,
            child: AnimatedSlide(
              offset: visible ? Offset.zero : const Offset(0, -1.5),
              duration: slide,
              curve: Curves.easeOut,
              onEnd: _slid,
              child: SafeArea(
                bottom: false,
                minimum: const EdgeInsets.all(AppSpacing.gap),
                child: _present
                    ? _Banner(
                        backOnline: _lastMessage == _Showing.backOnline,
                        onTap: _hide,
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.backOnline, required this.onTap});

  final bool backOnline;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final message = backOnline
        ? OfflineBanner.backOnlineMessage
        : OfflineBanner.offlineMessage;
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      liveRegion: true,
      button: true,
      onTapHint: OfflineBanner.hideHint,
      child: Material(
        color: backOnline ? AppColors.teal : AppColors.ink,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.gap,
                vertical: AppSpacing.gapSmall,
              ),
              child: Row(
                children: [
                  Icon(
                    backOnline ? Icons.check_rounded : Icons.wifi_off_rounded,
                    color: backOnline ? AppColors.onTeal : AppColors.amber,
                  ),
                  const SizedBox(width: AppSpacing.gapSmall),
                  Expanded(
                    child: Text(
                      message,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.onTeal,
                        fontWeight: backOnline ? FontWeight.w600 : null,
                      ),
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
