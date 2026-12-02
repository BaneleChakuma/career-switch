import 'package:flutter/foundation.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

import 'analytics.dart';
import 'analytics_event.dart';

/// PostHog, set up for privacy (#129):
///
/// - starts opted out, and is opted in only while consent allows it;
/// - no session replay, surveys, feature flags, person profiles, lifecycle
///   autocapture, push tracking or PostHog error capture (Sentry does
///   crashes);
/// - a `beforeSend` that drops any event not on the allow-list, as a
///   second guard behind [AnalyticsEvent].
class PostHogAnalytics implements Analytics {
  PostHogAnalytics._();

  /// Sets PostHog up, or returns null when there is no [key] (local runs
  /// without one, and web until Sprint 13).
  static Future<PostHogAnalytics?> start({
    required String key,
    required String host,
    required String environment,
    required bool allowed,
  }) async {
    if (key.isEmpty || kIsWeb) return null;
    final config = PostHogConfig(key)
      ..host = host
      ..optOut = !allowed
      ..personProfiles = PostHogPersonProfiles.never
      ..captureApplicationLifecycleEvents = false
      ..sessionReplay = false
      ..surveys = false
      ..preloadFeatureFlags = false
      ..sendFeatureFlagEvent = false
      ..capturePushNotificationSubscriptions = false
      ..capturePushNotificationOpened = false
      ..beforeSend = [_allowListed];
    await Posthog().setup(config);
    // Lets the dev and prod events be told apart in the one project.
    await Posthog().register('environment', environment);
    return PostHogAnalytics._();
  }

  static PostHogEvent? _allowListed(PostHogEvent event) =>
      isAllowedEvent(event.event, event.properties ?? const {}) ? event : null;

  /// Follows the consent choice: opted in only after a yes.
  Future<void> setAllowed(bool allowed) =>
      allowed ? Posthog().optIn() : Posthog().optOut();

  @override
  void capture(AnalyticsEvent event) {
    Posthog().capture(eventName: event.name, properties: event.properties);
  }
}
