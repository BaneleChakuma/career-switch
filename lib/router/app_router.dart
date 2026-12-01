import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/sign_in_coming_soon_screen.dart';
import '../features/errors/not_found_screen.dart';
import '../features/gallery/widget_gallery_screen.dart';
import '../features/onboarding/welcome_screen.dart';
import '../features/placeholders/placeholder_screen.dart';
import 'routes.dart';

/// Placeholder quiz length so the flow can be walked through. Sprint 2
/// replaces it with the number of questions in the quiz data.
const int placeholderQuizLength = 8;

/// Placeholder role for walking from Top matches to Role overview.
/// Sprint 4 links each match card to its own role.
const String placeholderRoleSlug = 'qa-tester';

/// Builds the app's router.
///
/// A function rather than a global, so each test (and each app instance)
/// gets its own router with fresh history.
GoRouter createRouter({
  String initialLocation = Routes.welcome,
  bool includeGallery = false,
}) {
  return GoRouter(
    initialLocation: initialLocation,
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
          if (step == null || step < 1 || step > placeholderQuizLength) {
            return const NotFoundScreen();
          }
          return PlaceholderScreen(
            key: ValueKey(step),
            title: switch (step) {
              1 => '02 Quiz Q1 – Current job',
              2 => '03 Quiz Q2 – Main tasks',
              _ => 'Quiz Q$step',
            },
            next: step < placeholderQuizLength
                ? Routes.quiz(step + 1)
                : Routes.matches,
          );
        },
      ),
      GoRoute(
        path: Routes.matches,
        builder: (context, state) => PlaceholderScreen(
          title: '04 Top matches',
          next: Routes.role(placeholderRoleSlug),
        ),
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
        path: Routes.checkIn,
        builder: (context, state) =>
            const PlaceholderScreen(title: '09 Weekly check-in'),
      ),
      GoRoute(
        path: Routes.signIn,
        builder: (context, state) => const SignInComingSoonScreen(),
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
        if (route is GoRoute) route.path,
    ];
