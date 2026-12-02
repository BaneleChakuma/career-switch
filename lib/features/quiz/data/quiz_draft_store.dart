import 'package:shared_preferences/shared_preferences.dart';

/// Where an unfinished quiz is kept between app runs (#121).
///
/// An interface, so widget tests use [InMemoryQuizDraftStore] and never
/// touch the platform plugin. The text format is `quiz_draft.dart`'s job.
abstract interface class QuizDraftStore {
  /// The saved draft, or null if there is none.
  Future<String?> read();

  Future<void> write(String draft);

  /// Forgets the draft (the quiz was finished or started again).
  Future<void> clear();
}

/// The real store: shared_preferences, on this phone only. Guests have no
/// account, so their answers never leave the device. (Accounts in Sprint 5
/// can sync them.)
class SharedPreferencesQuizDraftStore implements QuizDraftStore {
  SharedPreferencesQuizDraftStore([this._injected]);

  /// Never rename: saved drafts would be lost.
  static const String key = 'quiz_draft';

  final SharedPreferencesAsync? _injected;

  // Created on first use, so building the app (as widget tests do) never
  // needs the platform plugin.
  late final SharedPreferencesAsync _prefs =
      _injected ?? SharedPreferencesAsync();

  @override
  Future<String?> read() => _prefs.getString(key);

  @override
  Future<void> write(String draft) => _prefs.setString(key, draft);

  @override
  Future<void> clear() => _prefs.remove(key);
}

/// A store that forgets everything when the app closes. For tests.
class InMemoryQuizDraftStore implements QuizDraftStore {
  InMemoryQuizDraftStore([this.saved]);

  String? saved;

  @override
  Future<String?> read() async => saved;

  @override
  Future<void> write(String draft) async => saved = draft;

  @override
  Future<void> clear() async => saved = null;
}
