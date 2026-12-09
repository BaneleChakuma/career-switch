import 'package:material_ui/material_ui.dart';

/// Colours from the Figma wireframes (minimalist, growth teal accent).
class AppColors {
  const AppColors._();

  static const Color teal = Color(0xFF0F766E);
  static const Color tealLight = Color(0xFFE6F2F1);
  static const Color ink = Color(0xFF1F2328);
  static const Color muted = Color(0xFF5F6368);
  static const Color line = Color(0xFFD1D5DB);
  static const Color soft = Color(0xFFF3F4F6);
  static const Color background = Color(0xFFFFFFFF);
  static const Color onTeal = Color(0xFFFFFFFF);

  // Illustrations only (loading and offline animations, #196).
  static const Color tealDark = Color(0xFF115E59);
  static const Color tealPale = Color(0xFF99F6E4);
  static const Color amber = Color(0xFFF59E0B);
  static const Color amberLight = Color(0xFFFEF3C7);
  static const Color shadow = Color(0x1A0F172A);

  /// Destructive actions such as Log out (prototype: Profile).
  static const Color danger = Color(0xFFB42318);
  static const Color dangerLine = Color(0xFFF3C4C0);
}

/// Spacing, size and radius tokens shared by every screen.
///
/// Values come from the Figma components page. Widgets use these names
/// instead of raw numbers so a design change is a one-line edit here.
class AppSpacing {
  const AppSpacing._();

  // Layout
  static const double screenPadding = 24;
  static const double gap = 16;
  static const double gapSmall = 12;
  static const double gapTiny = 8;
  static const double gapHairline = 6;

  // Logo on the Welcome screen (rounded square, icon inside).
  static const double logoSize = 56;
  static const double logoIconSize = 30;

  /// A mark inside a button, such as Google's "G" (prototype: 24px).
  static const double buttonMarkSize = 24;

  // Radii
  static const double radius = 14;
  static const double cardRadius = 16;
  static const double progressRadius = 4;

  // Buttons
  static const double buttonHeight = 52;
  static const double secondaryBorderWidth = 1.5;

  // Option (quiz answer)
  static const double optionPaddingH = 16;
  static const double optionPaddingV = 14;
  static const double optionIndicatorSize = 20;

  // Card
  static const double cardPadding = 16;

  // Borders
  static const double borderWidth = 1;
  static const double borderWidthSelected = 2;

  // Progress bar
  static const double progressHeight = 8;

  /// Material's minimum touch target, from the accessibility guidelines.
  static const double minTouchTarget = 48;

  // Text fields (prototype: 52 tall, 12 radius, 14 side padding).
  static const double fieldRadius = 12;
  static const double fieldPaddingH = 14;
  static const double fieldPaddingV = 14;
}

/// Animation durations, so motion feels the same everywhere.
class AppDurations {
  const AppDurations._();

  static const Duration short = Duration(milliseconds: 180);

  /// The stepping stones when the quiz starts: long enough for the
  /// stones to light up and the flag to rise (it's up at about 2.1 s).
  static const Duration quizStartBeat = Duration(milliseconds: 2200);

  /// The shuffling cards before the matches: long enough for one shuffle
  /// to settle with the best fit in front (at about 2.7 s).
  static const Duration matchesBeat = Duration(milliseconds: 2800);
}

class AppTheme {
  const AppTheme._();

  static const String fontFamily = 'Inter';

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.teal,
      primary: AppColors.teal,
      onPrimary: AppColors.onTeal,
      surface: AppColors.background,
      onSurface: AppColors.ink,
      outline: AppColors.line,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      // Text fields as in the prototype: a 1.5px grey outline that turns
      // teal when focused. Set here once so every field (the quiz's
      // "Something else" box now, sign-up and log-in later) matches.
      inputDecorationTheme: InputDecorationTheme(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.fieldPaddingH,
          vertical: AppSpacing.fieldPaddingV,
        ),
        hintStyle: const TextStyle(color: AppColors.muted),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.fieldRadius),
          borderSide: const BorderSide(
            color: AppColors.line,
            width: AppSpacing.secondaryBorderWidth,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.fieldRadius),
          borderSide: const BorderSide(
            color: AppColors.teal,
            width: AppSpacing.borderWidthSelected,
          ),
        ),
      ),
      // Figma uses no letter spacing. Material 3 adds some to several
      // styles by default, so every style sets it to 0.
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          letterSpacing: 0,
          fontSize: 28,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
          height: 1.3,
        ),
        // Quiz questions.
        headlineSmall: TextStyle(
          letterSpacing: 0,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
          height: 1.25,
        ),
        titleMedium: TextStyle(
          letterSpacing: 0,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
        // Card titles ("QA Tester").
        titleSmall: TextStyle(
          letterSpacing: 0,
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
          height: 1.4,
        ),
        bodyLarge: TextStyle(
          letterSpacing: 0,
          fontSize: 16,
          color: AppColors.ink,
          height: 1.4,
        ),
        bodyMedium: TextStyle(
          letterSpacing: 0,
          fontSize: 15,
          color: AppColors.muted,
          height: 1.4,
        ),
        // Card meta lines ("R15k–R21k a month").
        bodySmall: TextStyle(
          letterSpacing: 0,
          fontSize: 13,
          color: AppColors.muted,
          height: 1.4,
        ),
        // Button labels.
        labelLarge: TextStyle(
          letterSpacing: 0,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          height: 1.4,
        ),
        // Card accents ("92% match").
        labelMedium: TextStyle(
          letterSpacing: 0,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.teal,
          height: 1.4,
        ),
        // Small captions ("Question 1 of 8").
        labelSmall: TextStyle(
          letterSpacing: 0,
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: AppColors.muted,
          height: 1.4,
        ),
      ),
    );
  }
}
