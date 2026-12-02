import 'package:career_switch/observability/crash_scrubber.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

SentryEvent event() => SentryEvent(
      user: SentryUser(id: 'u1', email: 'thandi@example.com'),
      serverName: 'thandis-phone',
      // ignore: deprecated_member_use
      extra: {'answers': 'q01_a'},
      tags: {'role': 'qa'},
      message: SentryMessage('Saving "Nurse" for thandi@example.com failed'),
      exceptions: [
        SentryException(
          type: 'FormatException',
          value: "Bad value 'I am a nurse' at 0821234567",
        ),
      ],
      contexts: Contexts(device: SentryDevice(name: "Thandi's Galaxy")),
      breadcrumbs: [
        Breadcrumb(
          category: 'navigation',
          data: {'from': '/quiz/3', 'to': '/sign-in?email=a@b.co'},
        ),
        Breadcrumb(category: 'ui.click', message: 'I am a nurse'),
        Breadcrumb(category: 'console', message: 'answers: q01_a'),
      ],
    );

void main() {
  test('without consent, nothing is sent', () {
    expect(scrubEvent(event(), allowed: false), isNull);
  });

  test('with consent, personal details are removed', () {
    final sent = scrubEvent(event(), allowed: true)!;
    expect(sent.user, isNull);
    expect(sent.serverName, isNull);
    // ignore: deprecated_member_use
    expect(sent.extra, isNull);
    expect(sent.tags, isNull);
    expect(sent.contexts.device?.name, isNull);
    expect(sent.message!.formatted, 'Saving [text] for [email] failed');
    expect(sent.exceptions!.single.value, 'Bad value [text] at [number]');
    expect(sent.exceptions!.single.type, 'FormatException');
  });

  test('only safe breadcrumbs are kept, without query strings', () {
    final sent = scrubEvent(event(), allowed: true)!;
    expect(sent.breadcrumbs, hasLength(1));
    expect(sent.breadcrumbs!.single.data, {
      'from': '/quiz/3',
      'to': '/sign-in',
    });
  });

  test('taps and console lines are dropped as they happen', () {
    expect(scrubBreadcrumb(Breadcrumb(category: 'ui.click')), isNull);
    expect(scrubBreadcrumb(Breadcrumb(category: 'console')), isNull);
    expect(scrubBreadcrumb(null), isNull);
    expect(
      scrubBreadcrumb(Breadcrumb(category: 'app.lifecycle')),
      isNotNull,
    );
  });

  test('breadcrumb details that could be personal are dropped', () {
    final kept = scrubBreadcrumb(
      Breadcrumb(
        category: 'http',
        data: {
          'method': 'POST',
          'status_code': 400,
          'url': 'https://x.supabase.co/auth?email=a@b.co',
          'body': '{"email":"a@b.co"}',
        },
      ),
    )!;
    expect(kept.data, {
      'method': 'POST',
      'status_code': 400,
      'url': 'https://x.supabase.co/auth',
    });
  });

  test('redact leaves ordinary error text alone', () {
    expect(
      redact('RangeError: index 3 out of range 0..2'),
      'RangeError: index 3 out of range 0..2',
    );
  });
}
