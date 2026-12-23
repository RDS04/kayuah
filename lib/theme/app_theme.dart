import 'package:material_ui/material_ui.dart';

/// Palet natural dan ikonik Kayuh.
///
/// Desainnya sengaja flat: tanpa gradasi dan tanpa glow. Oranye rambu
/// menjadi warna utama, aspal untuk teks, hijau hutan untuk status
/// offline/berhasil, dan latar terang "Pagi cerah". Mode gelapnya
/// dilunakkan menjadi "Mode senja", bukan hitam pekat.
class AppColors {
  static const signOrange = Color(0xFFD94F1E);
  static const signOrangeSoft = Color(0xFFF06A32);
  static const asphalt = Color(0xFF141713);
  static const asphaltSoft = Color(0xFF39423B);
  static const forest = Color(0xFF1F5439);
  static const leaf = Color(0xFF4F8E3B);
  static const river = Color(0xFF3E7698);
  static const pagi = Color(0xFFF3F6F0);
  static const pagiCard = Color(0xFFFFFFFF);
  static const pagiLine = Color(0xFFB5C1B0);
  static const senja = Color(0xFF1F2621);
  static const senjaCard = Color(0xFF2B342E);
  static const senjaLine = Color(0xFF56655A);
  static const cream = Color(0xFFFFFFFF);
}

class AppTheme {
  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: AppColors.signOrange,
      onPrimary: Colors.white,
      secondary: AppColors.forest,
      onSecondary: Colors.white,
      tertiary: AppColors.river,
      surface: AppColors.pagiCard,
      onSurface: AppColors.asphalt,
      onSurfaceVariant: AppColors.asphaltSoft,
      outline: Color(0xFF6B7768),
      outlineVariant: AppColors.pagiLine,
      error: Color(0xFFB3261E),
    );
    return _base(scheme, AppColors.pagi);
  }

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: AppColors.signOrangeSoft,
      onPrimary: Colors.white,
      secondary: Color(0xFF8FC7A3),
      onSecondary: Color(0xFF173B28),
      tertiary: Color(0xFF9CC6DD),
      surface: AppColors.senjaCard,
      onSurface: AppColors.cream,
      onSurfaceVariant: Color(0xFFD5DDD1),
      outline: Color(0xFF8B9A88),
      outlineVariant: AppColors.senjaLine,
      error: Color(0xFFFFB4AB),
    );
    return _base(scheme, AppColors.senja);
  }

  static ThemeData _base(ColorScheme scheme, Color background) {
    final isDark = scheme.brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      textTheme: TextTheme(
        headlineLarge: TextStyle(
          color: scheme.onSurface,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.5,
        ),
        headlineMedium: TextStyle(
          color: scheme.onSurface,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.4,
        ),
        titleLarge: TextStyle(
          color: scheme.onSurface,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.3,
        ),
        titleMedium: TextStyle(
          color: scheme.onSurface,
          fontWeight: FontWeight.w800,
        ),
        bodyLarge: TextStyle(
          color: scheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
        bodyMedium: TextStyle(
          color: scheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
        labelLarge: TextStyle(
          color: scheme.onSurface,
          fontWeight: FontWeight.w800,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 22,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.4,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? const Color(0xFF262E28) : Colors.white,
        indicatorColor: AppColors.signOrange.withValues(alpha: isDark ? 0.30 : 0.18),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? AppColors.signOrange : scheme.onSurfaceVariant,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.signOrange,
          foregroundColor: Colors.white,
          disabledBackgroundColor: scheme.outlineVariant,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.outline, width: 1.6),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 0.2,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surface,
        selectedColor: AppColors.signOrange,
        secondarySelectedColor: AppColors.signOrange,
        labelStyle: TextStyle(
          color: scheme.onSurface,
          fontWeight: FontWeight.w800,
        ),
        secondaryLabelStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
        ),
        side: BorderSide(color: scheme.outline, width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        labelStyle: TextStyle(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: scheme.outline, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: scheme.outline, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.signOrange, width: 2.0),
        ),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: scheme.outline, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? AppColors.cream : AppColors.asphalt,
        contentTextStyle: TextStyle(
          color: isDark ? AppColors.asphalt : Colors.white,
          fontWeight: FontWeight.w700,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
