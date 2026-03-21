import 'package:flutter/material.dart';

class AppTheme {
  // School Color Palette - Enhanced for Premium Look
  static const Color primaryPurple   = Color(0xFF380029); // Deeper, Richer Purple
  static const Color secondaryPurple = Color(0xFF900067); // Vibrant Magenta Accent
  static const Color lilac           = Color(0xFFF4EDF2); // Extremely Soft Tint for backgrounds
  static const Color primaryYellow   = Color(0xFFFFCC00); // Brighter, punchier Gold
  static const Color accentYellow    = Color(0xFFFFEA99); // Soft Glow Yellow
  static const Color black           = Color(0xFF1E293B); // Slate-900 Dark
  static const Color white           = Color(0xFFFFFFFF);

  // Semantic Colors - Adjusted for vibrancy
  static const Color success  = Color(0xFF10B981); // Emerald-500
  static const Color warning  = Color(0xFFF59E0B); // Amber-500
  static const Color error    = Color(0xFFEF4444); // Red-500
  static const Color info     = Color(0xFF3B82F6); // Blue-500

  // Neutral
  static const Color backgroundLight = Color(0xFFF8FAFC); // Slate-50 Ultra Light
  static const Color backgroundWhite = Color(0xFFFFFFFF);
  static const Color textPrimary     = Color(0xFF0F172A); // Slate-900 High Contrast Text
  static const Color textSecondary   = Color(0xFF64748B); // Slate-500 Perfect Gray
  static const Color dividerColor    = Color(0xFFE2E8F0); // Slate-200 Clean borders
  static const Color cardBackground  = Color(0xFFFFFFFF);

  // RIASEC type colors (kept distinct for data visualization)
  static const Color riasecR = Color(0xFFE74C3C);
  static const Color riasecI = Color(0xFF2980B9);
  static const Color riasecA = Color(0xFF8E44AD);
  static const Color riasecS = Color(0xFF27AE60);
  static const Color riasecE = Color(0xFFE67E22);
  static const Color riasecC = Color(0xFF16A085);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryPurple,
        brightness: Brightness.light,
        primary: primaryPurple,
        secondary: primaryYellow,
        surface: backgroundWhite,
        onPrimary: white,
        onSecondary: black,
      ),
      scaffoldBackgroundColor: backgroundLight,
      appBarTheme: const AppBarTheme(
        elevation: 0,
        centerTitle: true,
        backgroundColor: primaryPurple,
        foregroundColor: white,
        titleTextStyle: TextStyle(
          color: white,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: white),
      ),
      cardTheme: CardThemeData(
        elevation: 6, // Higher base elevation for premium feel
        shadowColor: primaryPurple.withOpacity(0.08), // Tinted shadow
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20), // More rounded corners
        ),
        color: cardBackground,
        surfaceTintColor: Colors.transparent, // Prevent material 3 tinting overlay
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryPurple,
          foregroundColor: white,
          elevation: 4,
          shadowColor: primaryPurple.withOpacity(0.4),
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, letterSpacing: 0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryPurple,
          side: const BorderSide(color: primaryPurple, width: 2),
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, letterSpacing: 0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return primaryPurple;
            return white;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return white;
            return textSecondary;
          }),
          textStyle: WidgetStateProperty.all(const TextStyle(fontWeight: FontWeight.w600)),
        ),
      ),
      drawerTheme: const DrawerThemeData(
        backgroundColor: white,
        elevation: 16,
      ),
      inputDecorationTheme: InputDecorationTheme(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: dividerColor.withOpacity(0.5)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: dividerColor.withOpacity(0.5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primaryPurple, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: error, width: 2),
        ),
        filled: true,
        fillColor: backgroundLight,
        prefixIconColor: primaryPurple,
        labelStyle: const TextStyle(color: textSecondary, fontWeight: FontWeight.w500),
        floatingLabelStyle: const TextStyle(color: primaryPurple, fontWeight: FontWeight.bold),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: lilac,
        labelStyle: const TextStyle(color: primaryPurple, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: secondaryPurple,
        linearTrackColor: dividerColor,
      ),
    );
  }

  // Helper: Get RIASEC type color
  static Color riasecColor(String type) {
    switch (type.toUpperCase()) {
      case 'R': return riasecR;
      case 'I': return riasecI;
      case 'A': return riasecA;
      case 'S': return riasecS;
      case 'E': return riasecE;
      case 'C': return riasecC;
      default:  return primaryPurple;
    }
  }

  // Helper: Get RIASEC type full name
  static String riasecName(String type) {
    switch (type.toUpperCase()) {
      case 'R': return 'Realistic';
      case 'I': return 'Investigative';
      case 'A': return 'Artistic';
      case 'S': return 'Social';
      case 'E': return 'Enterprising';
      case 'C': return 'Conventional';
      default:  return type;
    }
  }

  // Helper: Get RIASEC type descriptor
  static String riasecDescriptor(String type) {
    switch (type.toUpperCase()) {
      case 'R': return 'Doers';
      case 'I': return 'Thinkers';
      case 'A': return 'Creators';
      case 'S': return 'Helpers';
      case 'E': return 'Persuaders';
      case 'C': return 'Organizers';
      default:  return '';
    }
  }
}