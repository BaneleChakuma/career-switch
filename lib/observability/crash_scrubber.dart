/// Keeps personal information out of crash reports (#129).
///
/// Sentry only attaches user details itself when `sendDefaultPii` is on
/// (it is off), but errors and breadcrumbs can still carry what someone
/// typed or picked. These run in Sentry's `beforeSend` and
/// `beforeBreadcrumb`, and are pure functions so they are unit tested.
library;

import 'package:sentry_flutter/sentry_flutter.dart';

/// Breadcrumb kinds worth keeping. Everything else is dropped: taps can
/// carry an answer's label, and console lines can carry anything.
const Set<String> keptBreadcrumbCategories = {
  'navigation', // which screen, e.g. /quiz/12
  'app.lifecycle',
  'ui.lifecycle',
  'device.orientation',
  'device.event',
  'http', // method, status and address, with the query removed
};

final RegExp _email = RegExp(r'[^\s@"]+@[^\s@"]+\.[a-zA-Z]{2,}');
final RegExp _quoted = RegExp(r'"[^"]*"' "|'[^']*'");
final RegExp _longNumber = RegExp(r'\d{7,}');

/// Hides emails, anything in quotes and long numbers (phone or ID
/// numbers) in [text]. Error messages often quote the value that failed,
/// which could be something the person typed.
String redact(String text) => text
    .replaceAll(_email, '[email]')
    .replaceAll(_quoted, '[text]')
    .replaceAll(_longNumber, '[number]');

/// The report to send, or null to send nothing: when the person hasn't
/// agreed to crash reports ([allowed] false), nothing leaves the phone.
SentryEvent? scrubEvent(SentryEvent event, {required bool allowed}) {
  if (!allowed) return null;
  event.user = null;
  event.request = null;
  event.serverName = null;
  // Deprecated, but plugins can still fill it, so clear it anyway.
  // ignore: deprecated_member_use
  event.extra = null;
  event.tags = null;
  event.contexts.device?.name = null; // phones are often named after people
  final message = event.message;
  if (message != null) message.formatted = redact(message.formatted);
  for (final exception in event.exceptions ?? const <SentryException>[]) {
    final value = exception.value;
    if (value != null) exception.value = redact(value);
  }
  final breadcrumbs = event.breadcrumbs;
  if (breadcrumbs != null) {
    event.breadcrumbs = breadcrumbs.map(scrubBreadcrumb).nonNulls.toList();
  }
  return event;
}

/// The breadcrumb to keep, or null to drop it.
Breadcrumb? scrubBreadcrumb(Breadcrumb? breadcrumb) {
  if (breadcrumb == null) return null;
  if (!keptBreadcrumbCategories.contains(breadcrumb.category)) return null;
  final message = breadcrumb.message;
  if (message != null) breadcrumb.message = redact(message);
  final data = breadcrumb.data;
  if (data != null) {
    breadcrumb.data = {
      for (final MapEntry(:key, :value) in data.entries)
        if (_keptData.contains(key))
          key: value is String ? _withoutQuery(value) : value,
    };
  }
  return breadcrumb;
}

/// Breadcrumb details that hold no personal information.
const Set<String> _keptData = {
  'from',
  'to',
  'state',
  'method',
  'status_code',
  'url',
  'reason',
  'action',
};

/// A path or address without its query, which can carry an email
/// (e.g. a sign-in link).
String _withoutQuery(String value) => value.split('?').first;
