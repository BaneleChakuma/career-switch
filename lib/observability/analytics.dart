import 'package:material_ui/material_ui.dart';

import 'analytics_event.dart';

/// Where screens send analytics events (#19). Screens don't know about
/// PostHog, so tests can record events instead, and consent is checked
/// in one place.
abstract interface class Analytics {
  void capture(AnalyticsEvent event);
}

/// Sends nothing: tests, web (until Sprint 13), and builds without a key.
class NoAnalytics implements Analytics {
  const NoAnalytics();

  @override
  void capture(AnalyticsEvent event) {}
}

/// Passes events on only while [allowed] says yes: the person agreed to
/// "Help us improve" (#18), under the current privacy policy.
class ConsentedAnalytics implements Analytics {
  const ConsentedAnalytics(this._send, {required bool Function() allowed})
      : _allowed = allowed;

  final Analytics _send;
  final bool Function() _allowed;

  @override
  void capture(AnalyticsEvent event) {
    if (_allowed()) _send.capture(event);
  }
}

/// Keeps every event, for tests.
class RecordingAnalytics implements Analytics {
  final List<AnalyticsEvent> events = [];

  List<String> get names => [for (final e in events) e.name];

  @override
  void capture(AnalyticsEvent event) => events.add(event);
}

class AnalyticsScope extends InheritedWidget {
  const AnalyticsScope({
    super.key,
    required this.analytics,
    required super.child,
  });

  final Analytics analytics;

  /// The app's analytics, or [NoAnalytics] when none is set up (widgets
  /// shown on their own in tests).
  static Analytics of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AnalyticsScope>()?.analytics ??
      const NoAnalytics();

  @override
  bool updateShouldNotify(AnalyticsScope oldWidget) =>
      analytics != oldWidget.analytics;
}
