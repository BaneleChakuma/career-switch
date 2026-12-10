import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'features/auth/data/auth_repository.dart';
import 'features/auth/presentation/auth_session.dart';
import 'features/connection/data/connection_monitor.dart';
import 'features/connection/presentation/connection_session.dart';
import 'features/connection/presentation/online_gate.dart';
import 'features/matching/data/chosen_role_store.dart';
import 'features/matching/data/results_repository.dart';
import 'features/matching/presentation/chosen_role_session.dart';
import 'features/pay/data/pay_repository.dart';
import 'features/pay/presentation/region_session.dart';
import 'features/privacy/data/consent_store.dart';
import 'features/privacy/presentation/consent_session.dart';
import 'features/quiz/data/quiz_draft_store.dart';
import 'features/quiz/data/quiz_repository.dart';
import 'features/quiz/presentation/quiz_session.dart';
import 'features/saved_results/data/saved_results_repository.dart';
import 'features/saved_results/presentation/saved_results_sync.dart';
import 'observability/analytics.dart';
import 'router/app_router.dart';
import 'router/routes.dart';
import 'theme/app_theme.dart';

/// True only in debug builds started with `--dart-define=GALLERY=true`.
/// `kDebugMode` is a compile-time constant, so release builds drop the
/// gallery entirely.
const bool showWidgetGallery = kDebugMode && bool.fromEnvironment('GALLERY');

class CareerSwitchApp extends StatefulWidget {
  const CareerSwitchApp({
    super.key,
    this.initialLocation,
    this.quizSession,
    this.regionSession,
    this.resultsContent,
    this.consentSession,
    this.analytics = const NoAnalytics(),
    this.authRepository = const NoAuthRepository(),
    this.connection = const AlwaysOnline(),
    this.chosenRoleSession,
    this.savedResults,
  });

  /// Where the app opens. Tests use it to start on a given screen.
  final String? initialLocation;

  /// The quiz and answers. Null (the normal case) loads the bundled quiz;
  /// tests pass a ready session with a small quiz. The app disposes it.
  final QuizSession? quizSession;

  /// The region step's wording and the saved region. Null (the normal
  /// case) loads the bundled copy and uses the device store; tests pass a
  /// ready session with an in-memory store. The app disposes it.
  final RegionSession? regionSession;

  /// The Top matches content: role catalogue, pay and wording. Null (the
  /// normal case) loads the bundled files; tests pass content read from
  /// disk, because assets can't load inside a widget test's fake clock.
  final Future<ResultsContent>? resultsContent;

  /// Privacy wording and consent decisions (#18). Null loads the bundled
  /// wording and the decisions saved on the phone.
  final ConsentSession? consentSession;

  /// Where screens send analytics events (#19). Sends nothing by default;
  /// main() passes PostHog behind the consent check.
  final Analytics analytics;

  /// Accounts (#21). Nobody can sign in by default; main() passes
  /// Supabase, and account tests pass a fake.
  final AuthRepository authRepository;

  /// Whether the phone has Wi-Fi or data, for the screens that need the
  /// internet. Always online by default; main() passes the phone's own.
  final ConnectionMonitor connection;

  /// The role picked with "Start this plan" (#23). Null keeps it on the
  /// phone; tests pass one with an in-memory store. The app disposes it.
  final ChosenRoleSession? chosenRoleSession;

  /// Where an account keeps its results (#23). Null saves nothing; main()
  /// passes Supabase.
  final SavedResultsRepository? savedResults;

  @override
  State<CareerSwitchApp> createState() => _CareerSwitchAppState();
}

class _CareerSwitchAppState extends State<CareerSwitchApp> {
  // Created once and kept in State, so rebuilding the app doesn't reset
  // the navigation history.
  late final GoRouter _router = createRouter(
    initialLocation: widget.initialLocation ??
        (showWidgetGallery ? Routes.gallery : Routes.welcome),
    includeGallery: kDebugMode,
    results: _results,
    auth: _authSession,
  );

  // Loaded once, so going back to Top matches doesn't load it again.
  late final Future<ResultsContent> _results =
      widget.resultsContent ?? loadResultsContent(rootBundle);

  // Above the router, so answers survive moving between quiz screens.
  // An unfinished quiz is saved on the phone, so it can be continued
  // after the app is closed (#121).
  late final QuizSession _quizSession = widget.quizSession ??
      QuizSession(
        loadQuiz(rootBundle),
        store: SharedPreferencesQuizDraftStore(),
      );

  late final RegionSession _regionSession = widget.regionSession ??
      RegionSession(
        copy: loadPayCopy(rootBundle),
        store: SharedPreferencesRegionStore(),
      );

  late final ConsentSession _consentSession = widget.consentSession ??
      ConsentSession(
        content: loadPrivacyContent(rootBundle),
        store: SharedPreferencesConsentStore(),
      );

  // Signing out clears what this phone remembers about the person: the
  // unfinished quiz and the region (#21). Consent choices stay, because
  // they're about this device's privacy settings, not about the person.
  late final AuthSession _authSession = AuthSession(
    widget.authRepository,
    clearLocalData: () async {
      _quizSession.reset();
      await _regionSession.choose(null);
      await _chosenRoleSession.choose(null);
    },
  );

  late final ChosenRoleSession _chosenRoleSession = widget.chosenRoleSession ??
      ChosenRoleSession(SharedPreferencesChosenRoleStore());

  late final ConnectionSession _connectionSession =
      ConnectionSession(widget.connection);

  SavedResultsSync? _savedResultsSync;

  @override
  void initState() {
    super.initState();
    final savedResults = widget.savedResults;
    if (savedResults == null) return;
    _savedResultsSync = SavedResultsSync(
      repository: savedResults,
      auth: _authSession,
      quiz: _quizSession,
      role: _chosenRoleSession,
      consent: _consentSession,
      connection: _connectionSession,
    );
  }

  @override
  void dispose() {
    _savedResultsSync?.dispose();
    _router.dispose();
    _connectionSession.dispose();
    _chosenRoleSession.dispose();
    _authSession.dispose();
    _consentSession.dispose();
    _quizSession.dispose();
    _regionSession.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Career Switch',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: _router,
      builder: (context, child) => ConnectionScope(
        session: _connectionSession,
        child: OnlineGate(
          child: AuthScope(
            session: _authSession,
            child: AnalyticsScope(
              analytics: widget.analytics,
              child: ConsentScope(
                session: _consentSession,
                child: QuizScope(
                  session: _quizSession,
                  child: RegionScope(
                    session: _regionSession,
                    child: ChosenRoleScope(
                      session: _chosenRoleSession,
                      child: child!,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
