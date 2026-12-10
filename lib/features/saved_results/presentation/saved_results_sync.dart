import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../auth/presentation/auth_session.dart';
import '../../connection/presentation/connection_session.dart';
import '../../matching/domain/match_scorer.dart';
import '../../matching/presentation/chosen_role_session.dart';
import '../../privacy/domain/consent.dart';
import '../../privacy/presentation/consent_session.dart';
import '../../quiz/domain/quiz_draft.dart';
import '../../quiz/presentation/quiz_session.dart';
import '../data/saved_results_repository.dart';
import '../domain/saved_results.dart';

/// Keeps the account's saved results and this phone the same (#23).
///
/// It listens to the app's sessions rather than being called by screens,
/// so no screen can forget to save:
///
/// - **Signing in** (or opening the app signed in) brings back what the
///   account saved. A quiz finished, or a role picked, on this phone since
///   the app opened is newer, so it wins.
/// - **After that**, a finished quiz or a new role is saved, but only once
///   the person has agreed to "Save your results?" (#18).
///
/// Something missing on the phone never erases what the account has. A
/// failure is logged and tried again at the next change, including the
/// connection coming back.
class SavedResultsSync {
  SavedResultsSync({
    required this.repository,
    required this.auth,
    required this.quiz,
    required this.role,
    required this.consent,
    required this.connection,
  }) : _changes = Listenable.merge([auth, quiz, role, consent, connection]) {
    _changes.addListener(_onChange);
    _onChange();
  }

  final SavedResultsRepository repository;
  final AuthSession auth;
  final QuizSession quiz;
  final ChosenRoleSession role;
  final ConsentSession consent;
  final ConnectionSession connection;
  final Listenable _changes;

  /// Whose results [_saved] is. Null until they've been loaded.
  String? _owner;

  /// What the account holds, as far as we know.
  SavedResults _saved = const SavedResults();

  bool _running = false;
  bool _changedMeanwhile = false;
  bool _disposed = false;

  void _onChange() {
    if (_running) {
      _changedMeanwhile = true;
    } else {
      unawaited(_run());
    }
  }

  /// One step at a time, so two saves can't arrive in the wrong order.
  Future<void> _run() async {
    _running = true;
    try {
      do {
        _changedMeanwhile = false;
        await _step();
      } while (_changedMeanwhile && !_disposed);
    } catch (error) {
      // The type only: the message could hold what was being saved.
      debugPrint('Results could not be synced: ${error.runtimeType}');
    } finally {
      _running = false;
    }
  }

  Future<void> _step() async {
    final email = auth.email;
    if (email == null) {
      _owner = null;
      _saved = const SavedResults();
      return;
    }
    if (quiz.status == QuizLoadStatus.loading ||
        consent.status == ConsentLoadStatus.loading ||
        !role.isLoaded) {
      return; // each of them notifies when it's ready
    }

    if (_owner != email) {
      final loaded = await repository.load() ?? const SavedResults();
      // Signed out, or in as someone else, while that was loading.
      if (_disposed || auth.email != email) return;
      _saved = _bringBack(loaded);
      _owner = email;
    }

    if (!consent.allows(ConsentPurpose.saveData)) return;
    final now = _current();
    if (now == _saved) return;
    await repository.save(now);
    // Signed out meanwhile: [_saved] belongs to whoever is next.
    if (auth.email == email) _saved = now;
  }

  /// Puts what the account [loaded] on this phone. Returns it with the
  /// answers written the way this phone writes them (the database doesn't
  /// keep JSON key order), so they compare equal to the phone's.
  SavedResults _bringBack(SavedResults loaded) {
    final agreed = loaded.consent;
    if (agreed != null) consent.adopt(ConsentPurpose.saveData, agreed);

    final savedRole = loaded.chosenRole;
    if (savedRole != null && !role.pickedThisRun) {
      unawaited(role.choose(savedRole));
    }

    final content = quiz.quiz;
    final source = loaded.answers;
    if (content == null || source == null) return loaded;
    // Null when the quiz's questions have changed since: the options may
    // mean something else now, so those answers stay in the account only.
    final answers = decodeQuizDraft(content, source);
    if (answers == null) return loaded;
    quiz.restoreFinished(answers);
    return SavedResults(
      answers: encodeQuizDraft(content, answers),
      topRoles: loaded.topRoles,
      chosenRole: loaded.chosenRole,
      consent: loaded.consent,
    );
  }

  /// What the account should hold now: the phone's, or the account's own
  /// where the phone has nothing.
  SavedResults _current() {
    final content = quiz.quiz;
    final finished = quiz.finishedAnswers;
    final hasQuiz = content != null && finished != null;
    return SavedResults(
      answers: hasQuiz ? encodeQuizDraft(content, finished) : _saved.answers,
      topRoles: hasQuiz
          ? [
              for (final match in scoreMatches(content, finished))
                if (match.fit != null) match.role.id,
            ]
          : _saved.topRoles,
      chosenRole: role.roleId ?? _saved.chosenRole,
      consent: consent.record.decisionFor(ConsentPurpose.saveData),
    );
  }

  void dispose() {
    _disposed = true;
    _changes.removeListener(_onChange);
  }
}
