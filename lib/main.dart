import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'backend/backend_health.dart';
import 'config/env.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/data/google_account_picker.dart';
import 'features/connection/data/connection_monitor.dart';
import 'features/privacy/data/consent_store.dart';
import 'features/privacy/domain/consent.dart';
import 'features/privacy/presentation/consent_session.dart';
import 'features/saved_results/data/saved_results_repository.dart';
import 'observability/analytics.dart';
import 'observability/crash_reporting.dart';
import 'observability/posthog_analytics.dart';

// Everything runs in one error zone: see runGuarded.
void main() => runGuarded(_start);

Future<void> _start() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Throws a clear EnvException if the build was started without
  // --dart-define-from-file=env/<dev|prod>.json.
  final env = Env.fromBuild();

  await Supabase.initialize(
    url: env.supabaseUrl,
    publishableKey: env.supabasePublishableKey,
  );

  if (kDebugMode) {
    // Debug-only smoke test; never delays the first frame.
    checkBackendHealth(
      supabaseUrl: env.supabaseUrl,
      publishableKey: env.supabasePublishableKey,
    ).then((health) {
      debugPrint(
        'Backend $env: ${health.ok ? 'connected' : 'NOT connected'} '
        '(${health.detail})',
      );
    });
  }

  // Created here, not inside the app, because crash reports and analytics
  // must read the same consent choices the screens record (#18, #129).
  final consent = ConsentSession(
    content: loadPrivacyContent(rootBundle),
    store: SharedPreferencesConsentStore(),
  );
  bool analyticsAllowed() => consent.allows(ConsentPurpose.analytics);

  final posthog = await PostHogAnalytics.start(
    key: env.posthogKey,
    host: env.posthogHost,
    environment: env.environment.name,
    allowed: false, // opted in below, once the saved choice has loaded
  );
  if (posthog != null) {
    consent.addListener(() => posthog.setAllowed(analyticsAllowed()));
  }
  final analytics = posthog == null
      ? const NoAnalytics()
      : ConsentedAnalytics(posthog, allowed: analyticsAllowed);

  await startCrashReporting(
    dsn: env.sentryDsn,
    environment: env.environment.name,
    allowed: analyticsAllowed,
    runApp: () => runApp(
      CareerSwitchApp(
        consentSession: consent,
        analytics: analytics,
        connection: DeviceConnectionMonitor(),
        savedResults: SupabaseSavedResultsRepository(Supabase.instance.client),
        authRepository: SupabaseAuthRepository(
          Supabase.instance.client.auth,
          // The web app signs in with Google through a redirect instead
          // (Sprint 14), so the native picker is Android-only.
          google: env.hasGoogleSignIn && !kIsWeb
              ? NativeGoogleAccountPicker(env.googleWebClientId)
              : null,
        ),
      ),
    ),
  );
}
