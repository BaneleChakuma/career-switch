import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'router/app_router.dart';
import 'router/routes.dart';
import 'theme/app_theme.dart';

/// True only in debug builds started with `--dart-define=GALLERY=true`.
/// `kDebugMode` is a compile-time constant, so release builds drop the
/// gallery entirely.
const bool showWidgetGallery = kDebugMode && bool.fromEnvironment('GALLERY');

class CareerSwitchApp extends StatefulWidget {
  const CareerSwitchApp({super.key, this.initialLocation});

  /// Where the app opens. Tests use it to start on a given screen.
  final String? initialLocation;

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
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Career Switch',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: _router,
    );
  }
}
