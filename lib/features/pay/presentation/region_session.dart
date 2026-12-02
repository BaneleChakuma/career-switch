import 'package:material_ui/material_ui.dart';

import '../data/pay_repository.dart';
import '../domain/pay_copy.dart';
import '../domain/region.dart';

enum RegionLoadStatus { loading, ready, failed }

/// The region step's wording and the region this person chose.
///
/// Kept apart from the quiz's `QuizSession` on purpose: the region is not a
/// quiz answer and never reaches scoring. It only picks which pay range to
/// show (see docs/salary-data.md).
class RegionSession extends ChangeNotifier {
  /// Loads [copy] and the saved region from [store].
  RegionSession({required Future<PayCopy> copy, required RegionStore store})
      : _store = store {
    _load(copy);
  }

  /// A session that is already loaded. Used by tests.
  RegionSession.ready(PayCopy copy, this._store, {Region? region})
      : _copy = copy,
        _region = region,
        _status = RegionLoadStatus.ready;

  final RegionStore _store;
  RegionLoadStatus _status = RegionLoadStatus.loading;
  PayCopy? _copy;
  Region? _region;
  bool _disposed = false;

  RegionLoadStatus get status => _status;

  /// The wording, once [status] is [RegionLoadStatus.ready].
  PayCopy? get copy => _copy;

  /// The chosen region, or null if none was chosen or it was skipped.
  Region? get region => _region;

  Future<void> _load(Future<PayCopy> copy) async {
    try {
      _copy = await copy;
    } catch (error) {
      // The copy is bundled with the app, so this is a bug in our data:
      // loud in debug, and the step is skipped rather than blocking.
      debugPrint('Pay copy failed to load: $error');
      _status = RegionLoadStatus.failed;
      if (!_disposed) notifyListeners();
      return;
    }
    _region = await _readSaved();
    _status = RegionLoadStatus.ready;
    if (!_disposed) notifyListeners();
  }

  Future<Region?> _readSaved() async {
    try {
      return await _store.read();
    } catch (error) {
      // A storage problem shouldn't block anyone: the region is optional,
      // and pay falls back to the national range without it.
      debugPrint('Saved region could not be read: $error');
      return null;
    }
  }

  /// Saves [region] on the device, or forgets it when null (Skip).
  Future<void> choose(Region? region) async {
    _region = region;
    notifyListeners();
    try {
      await _store.write(region);
    } catch (error) {
      // Still used for this run; it just won't be remembered.
      debugPrint('Region could not be saved: $error');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Makes the app's [RegionSession] available below it.
class RegionScope extends InheritedNotifier<RegionSession> {
  const RegionScope({
    super.key,
    required RegionSession session,
    required super.child,
  }) : super(notifier: session);

  static RegionSession of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<RegionScope>();
    assert(scope != null, 'No RegionScope above this widget');
    return scope!.notifier!;
  }
}
