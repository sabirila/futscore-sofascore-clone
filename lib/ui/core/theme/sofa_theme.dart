import 'package:material_ui/material_ui.dart';

class SofaColors {
  static const Color background = Color(0xFF0E1117);
  static const Color surface = Color(0xFF161B24);
  static const Color surfaceElevated = Color(0xFF1E2533);
  static const Color border = Color(0xFF263042);

  static const Color primary = Color(0xFF374DF5);
  static const Color primarySoft = Color(0xFF233080);
  static const Color liveGreen = Color(0xFF00C853);
  static const Color ratingElite = Color(0xFF00BFA5);
  static const Color ratingGood = Color(0xFF34C759);
  static const Color ratingAverage = Color(0xFFF5B700);
  static const Color ratingLow = Color(0xFFEF4444);

  static const Color rumorAmber = Color(0xFFFFA726);
  static const Color loanSky = Color(0xFF38BDF8);
  static const Color freePurple = Color(0xFFA855F7);

  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  static Color ratingColor(double rating) {
    if (rating >= 8.0) return ratingElite;
    if (rating >= 7.0) return ratingGood;
    if (rating >= 6.2) return ratingAverage;
    return ratingLow;
  }

  static String formatEuroMillions(double millions) {
    if (millions >= 1000) {
      return '€ ${(millions / 1000).toStringAsFixed(2)}B';
    }
    if (millions == millions.roundToDouble()) {
      return '€ ${millions.toInt()}M';
    }
    return '€ ${millions.toStringAsFixed(1)}M';
  }
}

class SofaTheme {
  static ThemeData buildDarkTheme() {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: SofaColors.background,
      colorScheme: const ColorScheme.dark(
        primary: SofaColors.primary,
        secondary: SofaColors.liveGreen,
        surface: SofaColors.surface,
        onPrimary: Colors.white,
        onSurface: SofaColors.textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: SofaColors.surface,
        foregroundColor: SofaColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: SofaColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: SofaColors.border, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      dividerColor: SofaColors.border,
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: SofaColors.surface,
        indicatorColor: SofaColors.primary.withValues(alpha: 0.22),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected
                ? SofaColors.textPrimary
                : SofaColors.textSecondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: isSelected ? SofaColors.primary : SofaColors.textSecondary,
            size: 22,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: SofaColors.surfaceElevated,
        hintStyle: const TextStyle(
          color: SofaColors.textMuted,
          fontSize: 14,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: SofaColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: SofaColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: SofaColors.primary, width: 1.4),
        ),
      ),
    );
  }
}
