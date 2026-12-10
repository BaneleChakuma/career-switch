import 'package:sentry_flutter/sentry_flutter.dart';

import 'crash_scrubber.dart';

/// Runs the whole of `main` in one error zone that Sentry knows about.
///
/// Flutter has to be set up (`ensureInitialized`) in the same zone that
/// later calls `runApp`. On the web, where Flutter's global error hook
/// doesn't exist, Sentry would otherwise start its own zone around
/// `runApp`, and debug builds warn "Zone mismatch". Started inside this
/// zone, Sentry reuses it, and errors thrown before Sentry starts are still
/// caught here (they just aren't reported).
void runGuarded(Future<void> Function() body) {
  Sentry.runZonedGuarded(body, (error, stackTrace) {
    // Sentry reports these itself once it has started.
  });
}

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
