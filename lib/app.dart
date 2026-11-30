import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'features/gallery/widget_gallery_screen.dart';
import 'features/onboarding/welcome_screen.dart';
import 'theme/app_theme.dart';

/// True only in debug builds started with `--dart-define=GALLERY=true`.
/// `kDebugMode` is a compile-time constant, so release builds drop the
/// gallery entirely.
const bool showWidgetGallery = kDebugMode && bool.fromEnvironment('GALLERY');

class CareerSwitchApp extends StatelessWidget {
  const CareerSwitchApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Career Switch',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: showWidgetGallery
          ? const WidgetGalleryScreen()
          : const WelcomeScreen(),
    );
  }
}
