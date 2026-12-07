import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/presentation/auth_session.dart';
import '../features/auth/presentation/log_in_screen.dart';
import '../features/auth/presentation/sign_up_screen.dart';
import '../features/auth/presentation/forgot_password_screen.dart';
import '../features/auth/presentation/reset_password_screen.dart';
import '../features/auth/presentation/verify_email_screen.dart';
import '../features/errors/not_found_screen.dart';
import '../features/gallery/widget_gallery_screen.dart';
import '../features/matching/data/results_repository.dart';
import '../features/matching/presentation/top_matches_screen.dart';
import '../features/privacy/presentation/privacy_policy_screen.dart';
import '../features/onboarding/welcome_screen.dart';
import '../features/pay/presentation/region_step_screen.dart';
import '../features/placeholders/placeholder_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/quiz/presentation/quiz_question_screen.dart';
import '../widgets/app_nav_bar.dart';
import 'auth_redirect.dart';
import 'routes.dart';

/// Builds the app's router.
///
/// A function rather than a global, so each test (and each app instance)
/// gets its own router with fresh history.
///
/// [results] is the Top matches content (role catalogue, pay, wording),
/// loaded once by the app. Null makes the screen load it itself.
///
/// [auth] keeps signed-in people off the log-in screens (see
/// [authRedirect]); the router re-checks whenever it changes.
GoRouter createRouter({
  String initialLocation = Routes.welcome,
  bool includeGallery = false,
  Future<ResultsContent>? results,
  AuthSession? auth,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: auth,
    redirect: auth == null
        ? null
        : (context, state) => authRedirect(
              path: state.uri.path,
              signedIn: auth.isSignedIn,
              hasPendingEmail: auth.pendingEmail != null,
              hasPendingResetEmail: auth.pendingResetEmail != null,
            ),
    errorBuilder: (context, state) => const NotFoundScreen(),
    // Flat, top-level routes: screens are stacked with `push`, so Android
    // back always returns to whatever screen came before.
    routes: [
      GoRoute(
        path: Routes.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: Routes.quizPattern,
        builder: (context, state) {
          final step = int.tryParse(
            state.pathParameters[Routes.stepParam] ?? '',
          );
          if (step == null) return const NotFoundScreen();
          // The screen checks the upper bound once the quiz has loaded.
          return QuizQuestionScreen(
            key: ValueKey(step),
            step: step,
            resumed: state.uri.queryParameters[Routes.resumedParam] == 'true',
          );
        },
      ),
      GoRoute(
        path: Routes.region,
        builder: (context, state) => RegionStepScreen(
          editing: state.uri.queryParameters[Routes.editParam] == 'true',
        ),
      ),
      GoRoute(
        path: Routes.matches,
        builder: (context, state) => TopMatchesScreen(content: results),
      ),
      GoRoute(
        path: Routes.rolePattern,
        builder: (context, state) => const PlaceholderScreen(
          title: '05 Role overview',
          next: Routes.skills,
        ),
      ),
      GoRoute(
        path: Routes.skills,
        builder: (context, state) => const PlaceholderScreen(
          title: '06 Skills check',
          next: Routes.plan,
        ),
      ),
      // The tab screens share the bottom navigation (#119).
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(currentPath: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: Routes.plan,
            builder: (context, state) => const PlaceholderScreen(
              title: '07 Learning plan',
              next: Routes.home,
            ),
          ),
          GoRoute(
            path: Routes.home,
            builder: (context, state) => const PlaceholderScreen(
              title: '08 Home dashboard',
              next: Routes.checkIn,
            ),
          ),
          GoRoute(
            path: Routes.profile,
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),
      GoRoute(
        path: Routes.checkIn,
        builder: (context, state) =>
            const PlaceholderScreen(title: '09 Weekly check-in'),
      ),
      GoRoute(
        path: Routes.signIn,
        builder: (context, state) => const LogInScreen(),
      ),
      GoRoute(
        path: Routes.signUp,
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: Routes.verifyEmail,
        builder: (context, state) => const VerifyEmailScreen(),
      ),
      GoRoute(
        path: Routes.forgotPassword,
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: Routes.resetPassword,
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: Routes.privacy,
        builder: (context, state) => const PrivacyPolicyScreen(),
      ),
      if (includeGallery)
        GoRoute(
          path: Routes.gallery,
          builder: (context, state) => const WidgetGalleryScreen(),
        ),
    ],
  );
}

/// The paths registered on [router], for tests and debugging.
List<String> registeredPaths(GoRouter router) => [
      for (final route in router.configuration.routes)
        if (route is GoRoute)
          route.path
        else if (route is ShellRoute)
          for (final child in route.routes)
            if (child is GoRoute) child.path,
    ];
