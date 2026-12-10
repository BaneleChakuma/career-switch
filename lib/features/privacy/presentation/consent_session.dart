import 'package:material_ui/material_ui.dart';

import '../data/consent_store.dart';
import '../domain/consent.dart';
import '../domain/privacy_content.dart';

enum ConsentLoadStatus { loading, ready, failed }

/// The privacy wording and the person's consent decisions, for the whole
/// app. Analytics and crash reports read [allows] before sending anything.
class ConsentSession extends ChangeNotifier {
  ConsentSession({
    required Future<PrivacyContent> content,
    required ConsentStore store,
    DateTime Function()? clock,
  })  : _store = store,
        _clock = clock ?? DateTime.now {
    _load(content);
  }

  ConsentSession.ready(
    PrivacyContent content,
    this._store, {
    ConsentRecord? record,
    DateTime Function()? clock,
  })  : _content = content,
        _record = record ?? ConsentRecord(),
        _clock = clock ?? DateTime.now,
        _status = ConsentLoadStatus.ready;

  final ConsentStore _store;
  final DateTime Function() _clock;
  ConsentLoadStatus _status = ConsentLoadStatus.loading;
  PrivacyContent? _content;
  ConsentRecord _record = ConsentRecord();
  bool _disposed = false;

  ConsentLoadStatus get status => _status;
  PrivacyContent? get content => _content;
  ConsentRecord get record => _record;

  /// Whether the person said yes to [purpose] under the current policy.
  /// False while loading or if the wording failed to load: no consent
  /// means nothing is sent.
  bool allows(ConsentPurpose purpose) {
    final content = _content;
    return content != null && _record.allows(purpose, content.policyVersion);
  }

  bool needsAsking(ConsentPurpose purpose) {
    final content = _content;
    return content != null &&
        _record.needsAsking(purpose, content.policyVersion);
  }

  Future<void> _load(Future<PrivacyContent> content) async {
    try {
      _content = await content;
      _record = await _store.read();
      _status = ConsentLoadStatus.ready;
    } catch (error) {
      // Bundled wording is broken (a bug), or storage failed. Nothing is
      // allowed, and nothing is asked, rather than blocking the app.
      debugPrint('Privacy content or consent failed to load: $error');
      _status = ConsentLoadStatus.failed;
    }
    if (!_disposed) notifyListeners();
  }

  /// Records yes or no to [purpose], with the time and policy version.
  Future<void> decide(ConsentPurpose purpose, {required bool granted}) async {
    final content = _content;
    if (content == null) return;
    await _keep(
      purpose,
      ConsentDecision(
        granted: granted,
        policyVersion: content.policyVersion,
        decidedAt: _clock().toUtc(),
      ),
    );
  }

  /// Takes over a [decision] saved with the person's account (#23), so a
  /// new phone doesn't ask again. A choice made on this phone stays.
  Future<void> adopt(ConsentPurpose purpose, ConsentDecision decision) async {
    if (_content == null || _record.decisionFor(purpose) != null) return;
    await _keep(purpose, decision);
  }

  Future<void> _keep(ConsentPurpose purpose, ConsentDecision decision) async {
    _record = _record.withDecision(purpose, decision);
    notifyListeners();
    try {
      await _store.write(_record);
    } catch (error) {
      // Used for this run; asked again next time.
      debugPrint('Consent could not be saved: $error');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class ConsentScope extends InheritedNotifier<ConsentSession> {
  const ConsentScope({
    super.key,
    required ConsentSession session,
    required super.child,
  }) : super(notifier: session);

  static ConsentSession of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ConsentScope>();
    assert(scope != null, 'No ConsentScope above this widget');
    return scope!.notifier!;
  }

  /// The session, or null when the widget is shown on its own (as some
  /// widget tests do).
  static ConsentSession? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ConsentScope>()?.notifier;

  /// Reads the session without rebuilding when it changes, for callbacks.
  static ConsentSession read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<ConsentScope>();
    assert(scope != null, 'No ConsentScope above this widget');
    return scope!.notifier!;
  }
}
