import 'package:flutter/material.dart';

/// Obsidian & Electric Saffron Gold — Championship Night Broadcast Palette
class CricColors {
  // Deep obsidian arena surfaces
  static const Color bg = Color(0xFF08090D);
  static const Color bgTop = Color(0xFF141118);
  static const Color surface = Color(0xFF11131B);
  static const Color surface2 = Color(0xFF181C28);
  static const Color surface3 = Color(0xFF23283A);
  static const Color border = Color(0x2EFFB800); // crisp soft saffron rim
  static const Color borderNeutral = Color(0x2EFFFFFF);
  static const Color borderStrong = Color(0x52FFB800);

  // Typography colors
  static const Color textPrimary = Color(0xFFFFFDF7);
  static const Color textMuted = Color(0xFFA6ACBE);

  // Primary Electric Saffron Gold accents
  static const Color emerald = Color(0xFFFF9500); // mapped primary brand accent
  static const Color emeraldLight = Color(0xFFFFCA28); // bright gold highlight
  static const Color saffron = Color(0xFFFF8A00);
  static const Color saffronBright = Color(0xFFFFC42E);
  static const Color amberDeep = Color(0xFFD96200);

  // Broadcast semantic accents
  static const Color sky = Color(0xFF22D3EE); // Electric Turquoise (FOUR)
  static const Color skyDeep = Color(0xFF0891B2);
  static const Color gold = Color(0xFFFFB800); // Blazing Gold (SIX)
  static const Color goldLight = Color(0xFFFFE082);
  static const Color crimson = Color(0xFFFF3B5C); // Fiery Scarlet (WICKET)
  static const Color liveRed = Color(0xFFFF2E4D);
  static const Color violet = Color(0xFFC084FC); // Royal Amethyst (EXTRAS)

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFC42E), Color(0xFFFF8A00)],
  );

  static const LinearGradient arenaBackground = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF1A1208), Color(0xFF0B0C12), Color(0xFF07080C)],
  );

  static const List<({String name, String hex})> teamPresets = [
    (name: 'Royal Blue', hex: '#2563EB'),
    (name: 'Crimson Red', hex: '#E11D48'),
    (name: 'Saffron Gold', hex: '#F59E0B'),
    (name: 'Emerald Green', hex: '#10B981'),
    (name: 'Electric Violet', hex: '#8B5CF6'),
    (name: 'Turquoise Cyan', hex: '#06B6D4'),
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
    return bg.computeLuminance() > 0.42 ? const Color(0xFF0B0C12) : Colors.white;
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
      primary: CricColors.saffron,
      onPrimary: Color(0xFF1A0F00),
      secondary: CricColors.sky,
      onSecondary: Color(0xFF031B24),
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
      backgroundColor: const Color(0xF50D0F16),
      indicatorColor: CricColors.saffron.withValues(alpha: 0.22),
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
          color: selected ? CricColors.saffronBright : CricColors.textMuted,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? CricColors.saffronBright : CricColors.textMuted,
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
        borderSide: const BorderSide(color: CricColors.borderNeutral),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: CricColors.saffronBright, width: 1.8),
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
