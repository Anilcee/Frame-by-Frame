import 'package:material_ui/material_ui.dart';

class AppTokens {
  AppTokens._();

  // Colors — Dark Mode (OLED) + Cinema Crimson + Spotlight Gold
  static const Color bg = Color(0xFF000000);
  static const Color surface = Color(0xFF0E0F13);
  static const Color surfaceElevated = Color(0xFF16181F);
  static const Color surfaceSubtle = Color(0xFF1F222C);
  static const Color border = Color(0xFF232632);
  static const Color borderStrong = Color(0xFF34394A);

  static const Color accent = Color(0xFFE11D48);
  static const Color accentDark = Color(0xFF9F1239);
  static const Color heroStart = Color(0xFF230A14);
  static const Color heroEnd = Color(0xFF0A0B0F);

  static const Color gold = Color(0xFFD6A84F);
  static const Color silver = Color(0xFFA7B0BE);
  static const Color bronze = Color(0xFFB5774D);

  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);

  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFFA1A8B8);
  static const Color textMuted = Color(0xFF7A8294);

  // Typography Tri-Stack (Bold Typography Mobile)
  static const String fontSans = 'Inter';
  static const String fontSerif = 'PlayfairDisplay';
  static const String fontMono = 'JetBrainsMono';

  static TextStyle mono({
    double size = 12,
    FontWeight weight = FontWeight.w700,
    Color color = textSecondary,
    double letterSpacing = 1.2,
    double? height,
  }) =>
      TextStyle(
        fontFamily: fontMono,
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
        height: height,
      );

  static TextStyle serifItalic({
    double size = 15,
    Color color = textSecondary,
    double height = 1.35,
  }) =>
      TextStyle(
        fontFamily: fontSerif,
        fontStyle: FontStyle.italic,
        fontSize: size,
        color: color,
        height: height,
      );

  // Spacing (4/8dp rhythm)
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  // Layout constraints
  static const double maxContentWidth = 640;

  static double horizontalGutter(double viewportWidth) {
    if (viewportWidth < 380) return lg;
    if (viewportWidth < 600) return xl;
    return xxxl;
  }

  // Radii
  static const double radiusSm = 10;
  static const double radiusMd = 14;
  static const double radiusLg = 18;
  static const double radiusXl = 24;

  // Motion
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration normal = Duration(milliseconds: 240);

  static Duration motionDuration(
    BuildContext context, [
    Duration duration = fast,
  ]) {
    return MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
  }
}

class AppTheme {
  AppTheme._();

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: AppTokens.accent,
      onPrimary: Colors.white,
      secondary: AppTokens.gold,
      onSecondary: AppTokens.bg,
      surface: AppTokens.surface,
      onSurface: AppTokens.textPrimary,
      error: AppTokens.accent,
      onError: Colors.white,
      outline: AppTokens.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: AppTokens.fontSans,
      scaffoldBackgroundColor: AppTokens.bg,
      colorScheme: scheme,
      dividerTheme: const DividerThemeData(
        color: AppTokens.border,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppTokens.bg,
        foregroundColor: AppTokens.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: AppTokens.fontSans,
          color: AppTokens.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          height: 1.12,
          letterSpacing: -0.8,
          color: AppTokens.textPrimary,
        ),
        titleLarge: TextStyle(
          fontSize: 21,
          fontWeight: FontWeight.w800,
          height: 1.2,
          letterSpacing: -0.4,
          color: AppTokens.textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          height: 1.3,
          color: AppTokens.textPrimary,
        ),
        bodyLarge: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          height: 1.4,
          color: AppTokens.textPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          height: 1.4,
          color: AppTokens.textSecondary,
        ),
        labelLarge: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppTokens.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
          side: const BorderSide(color: AppTokens.border, width: 1),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppTokens.accent,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.xl,
            vertical: AppTokens.md,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          ),
          textStyle: const TextStyle(
            fontFamily: AppTokens.fontSans,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppTokens.textPrimary,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.lg,
            vertical: AppTokens.md,
          ),
          side: const BorderSide(color: AppTokens.borderStrong),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          ),
          textStyle: const TextStyle(
            fontFamily: AppTokens.fontSans,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppTokens.accent,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(
            fontFamily: AppTokens.fontSans,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppTokens.surfaceElevated,
        hintStyle: const TextStyle(color: AppTokens.textMuted),
        labelStyle: const TextStyle(color: AppTokens.textSecondary),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppTokens.lg,
          vertical: AppTokens.lg,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          borderSide: const BorderSide(color: AppTokens.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          borderSide: const BorderSide(color: AppTokens.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          borderSide: const BorderSide(color: AppTokens.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          borderSide: const BorderSide(color: AppTokens.accent, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppTokens.surfaceElevated,
        contentTextStyle: const TextStyle(
          fontFamily: AppTokens.fontSans,
          color: AppTokens.textPrimary,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          side: const BorderSide(color: AppTokens.borderStrong),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppTokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusLg),
          side: const BorderSide(color: AppTokens.borderStrong),
        ),
      ),
    );
  }
}
