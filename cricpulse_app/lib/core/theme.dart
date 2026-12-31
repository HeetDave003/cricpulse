import 'package:flutter/material.dart';

/// Carbon Pitch & Volt Lime — Athletic Dark Sports Broadcast Palette
class CricColors {
  // True carbon pitch surfaces
  static const Color bg = Color(0xFF090A0C);
  static const Color bgTop = Color(0xFF101512);
  static const Color surface = Color(0xFF121417);
  static const Color surface2 = Color(0xFF1A1D22);
  static const Color surface3 = Color(0xFF242830);
  static const Color border = Color(0x1AFFFFFF); // clean carbon hairline
  static const Color borderNeutral = Color(0x1FFFFFFF);
  static const Color borderStrong = Color(0x5200E676); // crisp volt rim

  // Typography colors
  static const Color textPrimary = Color(0xFFF4F6F5);
  static const Color textMuted = Color(0xFF8E969E);
  static const Color onPrimary = Color(0xFF05130A);

  // Primary Electric Volt Green & Lime accents (aliases kept for compatibility)
  static const Color emerald = Color(0xFF00E676); // Electric Volt Green
  static const Color emeraldLight = Color(0xFFB4FF39); // Razor Volt Lime
  static const Color saffron = Color(0xFF00E676);
  static const Color saffronBright = Color(0xFFB4FF39);
  static const Color amberDeep = Color(0xFF00B85C);

  // Broadcast semantic accents
  static const Color sky = Color(0xFF00D4FF); // Ice Cyan (FOUR)
  static const Color skyDeep = Color(0xFF0284C7);
  static const Color gold = Color(0xFFB4FF39); // Volt Lime (SIX)
  static const Color goldLight = Color(0xFFD9FF8C);
  static const Color crimson = Color(0xFFFF334B); // Signal Red (WICKET)
  static const Color liveRed = Color(0xFFFF243E);
  static const Color violet = Color(0xFFB06EFF); // Electric Violet (EXTRAS)

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFB4FF39), Color(0xFF00E676)],
  );

  static const LinearGradient arenaBackground = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF0F1612), Color(0xFF090A0C), Color(0xFF090A0C)],
  );

  static const List<({String name, String hex})> teamPresets = [
    (name: 'Royal Blue', hex: '#2563EB'),
    (name: 'Crimson Red', hex: '#E11D48'),
    (name: 'Volt Green', hex: '#00E676'),
    (name: 'Saffron Gold', hex: '#F59E0B'),
    (name: 'Electric Violet', hex: '#8B5CF6'),
    (name: 'Ice Cyan', hex: '#06B6D4'),
    (name: 'Neon Magenta', hex: '#EC4899'),
    (name: 'Blaze Orange', hex: '#F97316'),
    (name: 'Indigo Night', hex: '#4F46E5'),
    (name: 'Teal Pulse', hex: '#14B8A6'),
  ];

  static Color fromHex(String hex, {Color fallback = const Color(0xFF2563EB)}) {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length != 6) return fallback;
    final parsed = int.tryParse('FF$cleaned', radix: 16);
    if (parsed == null) return fallback;
    return Color(parsed);
  }

  static Color contrastOn(Color bg) {
    return bg.computeLuminance() > 0.42 ? const Color(0xFF090A0C) : Colors.white;
  }
}

class CricText {
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static TextStyle display(
    double size, {
    FontWeight weight = FontWeight.w800,
    Color color = CricColors.textPrimary,
    double height = 1.0,
    double letterSpacing = 0.4,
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
      onPrimary: CricColors.onPrimary,
      secondary: CricColors.sky,
      onSecondary: Color(0xFF031922),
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
      backgroundColor: const Color(0xFF0C0E11),
      indicatorColor: CricColors.emerald.withValues(alpha: 0.20),
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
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
    dialogTheme: DialogThemeData(
      backgroundColor: CricColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: CricColors.borderNeutral),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: CricColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    dividerColor: CricColors.borderNeutral,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: CricColors.surface2,
      hintStyle: const TextStyle(color: CricColors.textMuted, fontSize: 14),
      labelStyle: const TextStyle(color: CricColors.textMuted, fontSize: 13),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: CricColors.borderNeutral),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: CricColors.emerald, width: 1.8),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: CricColors.surface2,
      contentTextStyle: const TextStyle(
        color: CricColors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: CricColors.borderStrong),
      ),
    ),
  );
}
