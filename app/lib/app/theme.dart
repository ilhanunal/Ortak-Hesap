import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Design tokens from the Milestone 1 design justification PDF.
/// Seed colour: deep teal #0B6B63. Debts use terracotta, not red.
class AppColors {
  AppColors._();

  static const seed = Color(0xFF0B6B63);

  // Light scheme
  static const primary = Color(0xFF0B6B63);
  static const onPrimary = Color(0xFFFFFFFF);
  static const primaryContainer = Color(0xFFB8F0E7);
  static const onPrimaryContainer = Color(0xFF00201C);
  static const tertiary = Color(0xFF9A4521); // "you owe"
  static const onTertiary = Color(0xFFFFFFFF);
  static const tertiaryContainer = Color(0xFFFFDBCC);
  static const onTertiaryContainer = Color(0xFF3A0C00);
  static const surface = Color(0xFFF5FAF8);
  static const onSurface = Color(0xFF171D1C);
  static const onSurfaceVariant = Color(0xFF3F4947);
  static const outline = Color(0xFF6F7977);
  static const outlineVariant = Color(0xFFD5E0DD);
  static const error = Color(0xFFBA1A1A);

  // Dark scheme
  static const darkPrimary = Color(0xFF82D5CA);
  static const darkSurface = Color(0xFF0E1514);
  static const darkOnSurface = Color(0xFFDDE4E2);
  static const darkTertiary = Color(0xFFFFB596);
}

ColorScheme _lightScheme() => ColorScheme.fromSeed(seedColor: AppColors.seed)
    .copyWith(
  primary: AppColors.primary,
  onPrimary: AppColors.onPrimary,
  primaryContainer: AppColors.primaryContainer,
  onPrimaryContainer: AppColors.onPrimaryContainer,
  tertiary: AppColors.tertiary,
  onTertiary: AppColors.onTertiary,
  tertiaryContainer: AppColors.tertiaryContainer,
  onTertiaryContainer: AppColors.onTertiaryContainer,
  surface: AppColors.surface,
  onSurface: AppColors.onSurface,
  onSurfaceVariant: AppColors.onSurfaceVariant,
  outline: AppColors.outline,
  outlineVariant: AppColors.outlineVariant,
  error: AppColors.error,
);

ColorScheme _darkScheme() => ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      brightness: Brightness.dark,
    ).copyWith(
      primary: AppColors.darkPrimary,
      tertiary: AppColors.darkTertiary,
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkOnSurface,
    );

/// Plus Jakarta Sans for display/headline/title, Inter for body and labels.
/// Sizes follow the Material 3 type scale (sp, so system font scaling works).
TextTheme _textTheme(TextTheme base) {
  final inter = GoogleFonts.interTextTheme(base);
  TextStyle jakarta(TextStyle? s, FontWeight w) =>
      GoogleFonts.plusJakartaSans(textStyle: s, fontWeight: w);
  return inter.copyWith(
    displaySmall: jakarta(base.displaySmall, FontWeight.w700),
    headlineMedium: jakarta(base.headlineMedium, FontWeight.w700),
    headlineSmall: jakarta(base.headlineSmall, FontWeight.w700),
    titleLarge: jakarta(base.titleLarge, FontWeight.w600),
    titleMedium: GoogleFonts.inter(
        textStyle: base.titleMedium, fontWeight: FontWeight.w600),
    labelLarge:
        GoogleFonts.inter(textStyle: base.labelLarge, fontWeight: FontWeight.w600),
  );
}

ThemeData buildTheme(Brightness brightness) {
  final scheme = brightness == Brightness.light ? _lightScheme() : _darkScheme();
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    brightness: brightness,
  );
  return base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    textTheme: _textTheme(base.textTheme),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}
