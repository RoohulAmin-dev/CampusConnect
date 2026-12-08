import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.electricIndigo,
      brightness: brightness,
      primary: isDark ? const Color(0xFF9AA8FF) : AppColors.indigo,
      onPrimary: isDark ? AppColors.midnightBlue : AppColors.white,
      secondary: isDark ? const Color(0xFF5DD8C7) : AppColors.tealInk,
      surface: isDark ? const Color(0xFF171F2E) : AppColors.white,
      error: AppColors.error,
    );
    final instrumentSans = GoogleFonts.instrumentSansTextTheme();
    final mulish = GoogleFonts.mulishTextTheme();
    final textTheme = instrumentSans
        .copyWith(
          displayLarge: mulish.displayLarge?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
          headlineLarge: mulish.headlineLarge?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.25,
          ),
          headlineMedium: mulish.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.15,
          ),
          titleLarge: mulish.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        )
        .apply(
          bodyColor: isDark ? const Color(0xFFF4F6FA) : AppColors.midnightBlue,
          displayColor: isDark
              ? const Color(0xFFF4F6FA)
              : AppColors.midnightBlue,
        );
    final outline = isDark ? const Color(0xFF354052) : AppColors.outline;
    final surface = isDark ? const Color(0xFF171F2E) : AppColors.white;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: isDark
          ? const Color(0xFF101722)
          : AppColors.cloud,
      textTheme: textTheme,
      dividerColor: outline,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        hintStyle: TextStyle(
          color: isDark ? const Color(0xFF9AA6B8) : AppColors.textMuted,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: AppColors.electricIndigo,
            width: 2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.error),
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: outline),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: isDark ? scheme.primary : AppColors.indigo,
          foregroundColor: isDark ? scheme.onPrimary : AppColors.white,
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: isDark ? scheme.primary : AppColors.indigo,
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          side: BorderSide(color: outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      iconTheme: IconThemeData(
        color: isDark ? const Color(0xFFCFD7E5) : AppColors.textMuted,
      ),
    );
  }
}
