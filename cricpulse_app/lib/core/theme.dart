import 'package:flutter/material.dart';

class CricColors {
  static const Color bg = Color(0xFF050914);
  static const Color bgTop = Color(0xFF0B1426);
  static const Color surface = Color(0xFF0D1528);
  static const Color surface2 = Color(0xFF131E36);
  static const Color surface3 = Color(0xFF1B2B4B);
  static const Color border = Color(0x3394A3B8);
  static const Color borderStrong = Color(0x5994A3B8);

  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textMuted = Color(0xFF94A3B8);

  static const Color emerald = Color(0xFF10B981);
  static const Color emeraldLight = Color(0xFF34D399);
  static const Color sky = Color(0xFF38BDF8);
  static const Color skyDeep = Color(0xFF0284C7);
  static const Color gold = Color(0xFFF59E0B);
  static const Color goldLight = Color(0xFFFCD34D);
  static const Color crimson = Color(0xFFF43F5E);
  static const Color liveRed = Color(0xFFEF4444);
  static const Color violet = Color(0xFFA78BFA);

  static const List<({String name, String hex})> teamPresets = [
    (name: 'Royal Blue', hex: '#2563EB'),
    (name: 'Crimson Red', hex: '#DC2626'),
    (name: 'Solar Gold', hex: '#D97706'),
    (name: 'Emerald Green', hex: '#059669'),
    (name: 'Electric Violet', hex: '#7C3AED'),
    (name: 'Ocean Cyan', hex: '#0891B2'),
    (name: 'Neon Pink', hex: '#DB2777'),
    (name: 'Sunset Orange', hex: '#EA580C'),
    (name: 'Indigo Night', hex: '#4F46E5'),
    (name: 'Teal Pulse', hex: '#0D9488'),
  ];

  static Color fromHex(String hex, {Color fallback = const Color(0xFF2563EB)}) {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length != 6) return fallback;
    final parsed = int.tryParse('FF$cleaned', radix: 16);
    if (parsed == null) return fallback;
    return Color(parsed);
  }

  static String toHex(Color c) {
    final r = (c.r * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    final g = (c.g * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    final b = (c.b * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    return '#${r.toUpperCase()}${g.toUpperCase()}${b.toUpperCase()}';
  }

  static Color contrastOn(Color bg) {
    return bg.computeLuminance() > 0.42 ? const Color(0xFF07111F) : Colors.white;
  }
}

class CricText {
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static TextStyle display(
    double size, {
    FontWeight weight = FontWeight.w800,
    Color color = CricColors.textPrimary,
    double height = 1.0,
    double letterSpacing = 0.3,
  }) {
    return TextStyle(
      fontFamily: 'sans-serif-condensed',
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      fontFeatures: tabular,
    );
  }

  static TextStyle body(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color color = CricColors.textPrimary,
    double height = 1.3,
  }) {
    return TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      fontFeatures: tabular,
    );
  }
}

ThemeData buildCricPulseTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: CricColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: CricColors.emerald,
      onPrimary: Color(0xFF022C22),
      secondary: CricColors.sky,
      onSecondary: Color(0xFF042235),
      surface: CricColors.surface,
      onSurface: CricColors.textPrimary,
      error: CricColors.crimson,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      foregroundColor: CricColors.textPrimary,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: const Color(0xEE091020),
      indicatorColor: CricColors.emerald.withValues(alpha: 0.22),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? CricColors.emeraldLight : CricColors.textMuted,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? CricColors.emeraldLight : CricColors.textMuted,
          size: 22,
        );
      }),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: CricColors.surface2,
      hintStyle: const TextStyle(color: CricColors.textMuted, fontSize: 14),
      labelStyle: const TextStyle(color: CricColors.textMuted, fontSize: 13),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: CricColors.borderStrong),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: CricColors.emerald, width: 1.8),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: CricColors.surface2,
      contentTextStyle: const TextStyle(color: CricColors.textPrimary, fontWeight: FontWeight.w600),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: CricColors.borderStrong),
      ),
    ),
  );
}
