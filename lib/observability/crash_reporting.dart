import 'package:sentry_flutter/sentry_flutter.dart';

import 'crash_scrubber.dart';

/// Starts Sentry (#20) around [runApp], or just runs the app when there is
/// no [dsn] (local runs without one).
///
/// [allowed] is read for every report, so it follows the consent choice
/// (#18): without a yes, reports are dropped before they leave the phone.
Future<void> startCrashReporting({
  required String dsn,
  required String environment,
  required bool Function() allowed,
  required void Function() runApp,
}) async {
  if (dsn.isEmpty) {
    runApp();
    return;
  }
  await SentryFlutter.init(
    (options) {
      options
        ..dsn = dsn
        ..environment = environment
        // Never attach IP addresses, user details or request bodies.
        ..sendDefaultPii = false
        // Screens can show answers, so no screenshots or widget trees.
        ..attachScreenshot = false
        ..attachViewHierarchy = false
        // Crashes only: no performance tracing.
        ..tracesSampleRate = 0;
      // Set apart from the cascade: a `=>` closure inside a cascade would
      // swallow the next `..`.
      options.beforeSend =
          (event, hint) => scrubEvent(event, allowed: allowed());
      options.beforeBreadcrumb =
          (breadcrumb, hint) => scrubBreadcrumb(breadcrumb);
    },
    appRunner: runApp,
  );
}
