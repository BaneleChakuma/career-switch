import 'dart:async';

import 'package:career_switch/features/auth/presentation/auth_session.dart';
import 'package:career_switch/features/connection/data/connection_monitor.dart';
import 'package:career_switch/features/connection/presentation/connection_session.dart';
import 'package:career_switch/features/matching/data/chosen_role_store.dart';
import 'package:career_switch/features/matching/presentation/chosen_role_session.dart';
import 'package:career_switch/features/privacy/domain/consent.dart';
import 'package:career_switch/features/privacy/presentation/consent_session.dart';
import 'package:career_switch/features/quiz/domain/quiz_answers.dart';
import 'package:career_switch/features/quiz/domain/quiz_draft.dart';
import 'package:career_switch/features/quiz/presentation/quiz_session.dart';
import 'package:career_switch/features/saved_results/data/saved_results_repository.dart';
import 'package:career_switch/features/saved_results/domain/saved_results.dart';
import 'package:career_switch/features/saved_results/presentation/saved_results_sync.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_auth.dart';
import '../../helpers/test_privacy.dart';
import '../../helpers/test_quiz.dart';

const me = 'me@example.com';
const other = 'other@example.com';

/// Accounts' rows by email, like the table behind its RLS policies.
class FakeSavedResults implements SavedResultsRepository {
  FakeSavedResults(this.auth);

  final FakeAuthRepository auth;
  final Map<String, SavedResults> rows = {};
  int saves = 0;
  bool fail = false;

  /// When set, the next load waits for it.
  Completer<void>? loadGate;

  @override
  Future<SavedResults?> load() async {
    final email = auth.currentEmail!;
    final gate = loadGate;
    loadGate = null;
    await gate?.future;
    if (fail) throw StateError('down');
    return rows[email];
  }

  @override
  Future<void> save(SavedResults results) async {
    if (fail) throw StateError('down');
    saves++;
    rows[auth.currentEmail!] = results;
  }
}

void main() {
  final content = buildTestQuiz();
  final first = content.questions.first;
  final optionA = first.options[0].id;
  final optionB = first.options[1].id;
  QuizAnswers picked(String option) => const QuizAnswers().pick(first, option);
  String encoded(String option) => encodeQuizDraft(content, picked(option));

  late FakeAuthRepository repo;
  late FakeSavedResults server;
  late AuthSession auth;
  late QuizSession quiz;
  late ChosenRoleSession role;
  late ConsentSession consent;

  Future<void> start({
    String? signedInAs,
    bool? agreed = true,
    String? roleOnPhone,
    SavedResults? saved,
  }) async {
    repo = FakeAuthRepository(signedInAs: signedInAs)
      ..addAccount(me, 'pw')
      ..addAccount(other, 'pw');
    server = FakeSavedResults(repo);
    if (saved != null) server.rows[me] = saved;
    quiz = QuizSession.ready(content);
    role = ChosenRoleSession(InMemoryChosenRoleStore(roleOnPhone));
    consent = decidedConsent(
      decided: {if (agreed != null) ConsentPurpose.saveData: agreed},
    );
    auth = AuthSession(
      repo,
      clearLocalData: () async {
        quiz.reset();
        await role.choose(null);
      },
    );
    final sync = SavedResultsSync(
      repository: server,
      auth: auth,
      quiz: quiz,
      role: role,
      consent: consent,
      connection: ConnectionSession(const AlwaysOnline()),
    );
    addTearDown(sync.dispose);
    await pumpEventQueue();
  }

  Future<void> finishQuiz(String option) async {
    quiz
      ..pick(first, option)
      ..finish();
    await pumpEventQueue();
  }

  test('signed in: a finished quiz, its matches and the role are saved',
      () async {
    await start(signedInAs: me);
    await finishQuiz(optionA);
    await role.choose('qa');
    await pumpEventQueue();

    final row = server.rows[me]!;
    expect(row.answers, encoded(optionA));
    expect(row.topRoles, isNotEmpty);
    expect(row.chosenRole, 'qa');
    expect(row.consent!.granted, isTrue);
  });

  test('an unfinished quiz is not saved', () async {
    await start(signedInAs: me);
    quiz.pick(first, optionA);
    await pumpEventQueue();
    expect(server.rows[me]?.answers, isNull);
  });

  for (final agreed in [false, null]) {
    test('nothing is saved when consent is $agreed', () async {
      await start(signedInAs: me, agreed: agreed);
      await finishQuiz(optionA);
      await role.choose('qa');
      await pumpEventQueue();
      expect(server.saves, 0);
    });
  }

  test('signed out, nothing is saved; signing in then saves it', () async {
    await start();
    await finishQuiz(optionA);
    await role.choose('qa');
    await pumpEventQueue();
    expect(server.saves, 0);

    await auth.signIn(email: me, password: 'pw');
    await pumpEventQueue();
    expect(server.rows[me]!.answers, encoded(optionA));
    expect(server.rows[me]!.chosenRole, 'qa');
  });

  test('after a reinstall, signing in brings everything back', () async {
    final yes = ConsentDecision(
      granted: true,
      policyVersion: realPrivacyContent().policyVersion,
      decidedAt: DateTime.utc(2027),
    );
    await start(
      agreed: null,
      saved: SavedResults(
        answers: encoded(optionA),
        topRoles: const ['qa'],
        chosenRole: 'qa',
        consent: yes,
      ),
    );
    await auth.signIn(email: me, password: 'pw');
    await pumpEventQueue();

    expect(quiz.resultAnswers.selectedFor(first.id), [optionA]);
    expect(quiz.hasUnfinishedQuiz, isFalse);
    expect(role.roleId, 'qa');
    expect(consent.allows(ConsentPurpose.saveData), isTrue);
    expect(server.rows[me]!.answers, encoded(optionA));
  });

  test('a quiz under way is kept; the saved one is the result meanwhile',
      () async {
    await start(saved: SavedResults(answers: encoded(optionA)));
    quiz.pick(first, optionB);
    await auth.signIn(email: me, password: 'pw');
    await pumpEventQueue();
    expect(quiz.answers.selectedFor(first.id), [optionB]);
    expect(quiz.resultAnswers.selectedFor(first.id), [optionA]);

    quiz.finish();
    await pumpEventQueue();
    expect(server.rows[me]!.answers, encoded(optionB));
  });

  test('what was done on this phone before signing in wins', () async {
    await start(
      saved: SavedResults(answers: encoded(optionA), chosenRole: 'qa'),
    );
    await finishQuiz(optionB);
    await role.choose('data');
    await auth.signIn(email: me, password: 'pw');
    await pumpEventQueue();
    expect(server.rows[me]!.answers, encoded(optionB));
    expect(server.rows[me]!.chosenRole, 'data');
  });

  test('opening the app takes a role changed on another phone', () async {
    await start(
      signedInAs: me,
      roleOnPhone: 'qa',
      saved: const SavedResults(chosenRole: 'data'),
    );
    expect(role.roleId, 'data');
    expect(server.rows[me]!.chosenRole, 'data');
  });

  test('starting the quiz again does not erase the saved results', () async {
    await start(signedInAs: me);
    await finishQuiz(optionA);
    quiz.reset();
    await pumpEventQueue();
    expect(server.rows[me]!.answers, encoded(optionA));
  });

  test('answers to an older quiz stay in the account, unread', () async {
    const old = '{"version":-1,"selected":{},"otherText":{}}';
    await start(
      signedInAs: me,
      saved: const SavedResults(answers: old, chosenRole: 'qa'),
    );
    expect(quiz.finishedAnswers, isNull);
    expect(role.roleId, 'qa');
    expect(server.rows[me]!.answers, old);
  });

  test('log out keeps the account; the next person gets none of it', () async {
    await start(signedInAs: me);
    await finishQuiz(optionA);
    await role.choose('qa');
    await pumpEventQueue();
    await auth.signOut();
    await pumpEventQueue();
    await auth.signIn(email: other, password: 'pw');
    await pumpEventQueue();

    expect(server.rows[me]!.answers, encoded(optionA));
    expect(server.rows[me]!.chosenRole, 'qa');
    expect(server.rows[other]?.answers, isNull);
    expect(server.rows[other]?.chosenRole, isNull);
    expect(quiz.finishedAnswers, isNull);
  });

  test('a slow load for someone who logged out is thrown away', () async {
    await start(saved: SavedResults(answers: encoded(optionA)));
    final gate = server.loadGate = Completer<void>();
    await auth.signIn(email: me, password: 'pw');
    await pumpEventQueue();
    await auth.signOut();
    gate.complete();
    await pumpEventQueue();
    expect(quiz.finishedAnswers, isNull);
  });

  test('a failed save is tried again at the next change', () async {
    await start(signedInAs: me);
    server.fail = true;
    await finishQuiz(optionA);
    expect(server.rows[me]?.answers, isNull);
    server.fail = false;
    await role.choose('qa');
    await pumpEventQueue();
    expect(server.rows[me]!.answers, encoded(optionA));
  });

  test('a failed load never overwrites the account', () async {
    await start(saved: SavedResults(answers: encoded(optionA)));
    server.fail = true;
    await auth.signIn(email: me, password: 'pw');
    await role.choose('data');
    await pumpEventQueue();
    expect(server.saves, 0);
  });

  test('nothing changed, nothing saved again', () async {
    await start(signedInAs: me);
    await finishQuiz(optionA);
    final before = server.saves;
    await consent.decide(ConsentPurpose.analytics, granted: true);
    await pumpEventQueue();
    expect(server.saves, before);
  });

  group('SavedResults row', () {
    test('survives a round trip', () {
      final results = SavedResults(
        answers: encoded(optionA),
        topRoles: const ['qa', 'data'],
        chosenRole: 'qa',
        consent: ConsentDecision(
          granted: true,
          policyVersion: 2,
          decidedAt: DateTime.utc(2027),
        ),
      );
      expect(SavedResults.fromRow(results.toRow()), results);
    });

    test('unexpected values count as empty', () {
      expect(
        SavedResults.fromRow(const {
          'answers': 'text',
          'top_roles': 3,
          'chosen_role': 4,
          'consent': <Object?>[],
        }),
        const SavedResults(),
      );
    });
  });
}
