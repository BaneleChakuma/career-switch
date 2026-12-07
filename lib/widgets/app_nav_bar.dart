import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../router/routes.dart';
import '../theme/app_theme.dart';

/// One tab in [AppNavBar].
class AppNavTab {
  const AppNavTab(this.label, this.path, this.icon, this.selectedIcon);

  final String label;
  final String path;
  final IconData icon;
  final IconData selectedIcon;
}

/// The bottom navigation from the prototype (Home, Plan, Profile).
///
/// Jobs joins when the jobs screens exist (Sprint 11), so there's never a
/// tab that leads nowhere. Tabs use `go`, not `push`: switching tabs
/// replaces the screen, as bottom navigation does in other Android apps.
class AppNavBar extends StatelessWidget {
  const AppNavBar({super.key, required this.currentPath});

  /// The path of the screen on show, to highlight its tab.
  final String currentPath;

  static const List<AppNavTab> tabs = [
    AppNavTab('Home', Routes.home, Icons.home_outlined, Icons.home),
    AppNavTab('Plan', Routes.plan, Icons.map_outlined, Icons.map),
    AppNavTab('Profile', Routes.profile, Icons.person_outline, Icons.person),
  ];

  @override
  Widget build(BuildContext context) {
    final index = tabs.indexWhere((tab) => tab.path == currentPath);

    return NavigationBar(
      // -1 isn't allowed; a path outside the tabs highlights none, which
      // NavigationBar can't show, so it falls back to the first.
      selectedIndex: index < 0 ? 0 : index,
      backgroundColor: AppColors.background,
      indicatorColor: AppColors.tealLight,
      onDestinationSelected: (i) {
        if (i != index) context.go(tabs[i].path);
      },
      destinations: [
        for (final tab in tabs)
          NavigationDestination(
            icon: Icon(tab.icon),
            selectedIcon: Icon(tab.selectedIcon, color: AppColors.teal),
            label: tab.label,
          ),
      ],
    );
  }
}

/// The frame around the tab screens: the screen on top, the tabs below.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.currentPath, required this.child});

  final String currentPath;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: AppNavBar(currentPath: currentPath),
    );
  }
}
