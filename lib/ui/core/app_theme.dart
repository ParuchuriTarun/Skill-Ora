import 'package:flutter/material.dart';

/// Blue & White palette harmonized with the Skill Ora Logo.
class SkillOraColors {
  // Soft Claymorphism Canvas & Surfaces
  static const bg = Color(0xFFECF3FC);
  static const clayCanvas = Color(0xFFECF3FC);
  static const claySurface = Color(0xFFF9FCFF);
  static const clayTrack = Color(0xFFDDE9F8);
  static const clayShadow = Color(0xFF9BB6DA);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceAlt = Color(0xFFF2F7FD);
  static const border = Color(0xFFD8E6F7);

  // Ocean Blue Brand Accent (matched to Logo.png)
  static const primary = Color(0xFF258BE6);
  static const primarySoft = Color(0xFFE6F2FD);
  static const primaryMuted = Color(0xFFB5D9FA);

  // Complementary Blues
  static const secondary = Color(0xFF1A6EC4);
  static const success = Color(0xFF258BE6);
  static const warning = Color(0xFF1E40AF);
  static const danger = Color(0xFF132642);

  // Crisp Deep Navy-Ink Typography on White
  static const textPrimary = Color(0xFF132642);
  static const textSecondary = Color(0xFF4D6485);
  static const textTertiary = Color(0xFF7E94B2);
}

/// 8-point spacing scale.
class SkillOraSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
}

/// Consistent shape radius scale.
class SkillOraRadii {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 18;
  static const double xl = 24;
  static const double pill = 999;
}

class SkillOraTheme {
  static ThemeData lightTheme() {
    const scheme = ColorScheme.light(
      primary: SkillOraColors.primary,
      secondary: SkillOraColors.secondary,
      surface: SkillOraColors.surface,
      error: SkillOraColors.danger,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: SkillOraColors.textPrimary,
    );

    const tabular = [FontFeature.tabularFigures()];

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: SkillOraColors.bg,
      splashColor: SkillOraColors.primary.withValues(alpha: 0.08),
      highlightColor: Colors.transparent,
      textTheme: const TextTheme(
        displaySmall: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.7,
          height: 1.15,
          fontFeatures: tabular,
          color: SkillOraColors.textPrimary,
        ),
        headlineSmall: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          height: 1.2,
          color: SkillOraColors.textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.1,
          height: 1.3,
          color: SkillOraColors.textPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          height: 1.5,
          color: SkillOraColors.textPrimary,
        ),
        bodySmall: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w400,
          height: 1.4,
          color: SkillOraColors.textSecondary,
        ),
        labelSmall: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
          color: SkillOraColors.textTertiary,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: SkillOraColors.bg,
        foregroundColor: SkillOraColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
          color: SkillOraColors.textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: SkillOraColors.claySurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.9), width: 1.5),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: SkillOraColors.border,
        thickness: 1,
        space: 1,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return SkillOraColors.primary;
            }
            return SkillOraColors.surfaceAlt;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return Colors.white;
            }
            return SkillOraColors.textPrimary;
          }),
          side: WidgetStateProperty.all(
            const BorderSide(color: SkillOraColors.border),
          ),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(SkillOraRadii.md),
            ),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: SkillOraColors.surfaceAlt,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: const TextStyle(color: SkillOraColors.textSecondary),
        hintStyle: const TextStyle(color: SkillOraColors.textTertiary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SkillOraRadii.md),
          borderSide: const BorderSide(color: SkillOraColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SkillOraRadii.md),
          borderSide: const BorderSide(color: SkillOraColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SkillOraRadii.md),
          borderSide:
              const BorderSide(color: SkillOraColors.primary, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: SkillOraColors.primary,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SkillOraRadii.md),
          ),
          minimumSize: const Size(48, 46),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: SkillOraColors.primary,
          backgroundColor: SkillOraColors.surface,
          side: const BorderSide(color: SkillOraColors.border, width: 1.2),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SkillOraRadii.md),
          ),
          minimumSize: const Size(48, 46),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: SkillOraColors.primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return SkillOraColors.primary;
          }
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(Colors.white),
        side: const BorderSide(color: SkillOraColors.textSecondary, width: 1.5),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return SkillOraColors.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return SkillOraColors.primary;
          }
          return SkillOraColors.surfaceAlt;
        }),
        trackOutlineColor: WidgetStateProperty.all(SkillOraColors.border),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: SkillOraColors.primary,
        inactiveTrackColor: SkillOraColors.surfaceAlt,
        thumbColor: SkillOraColors.primary,
        overlayColor: SkillOraColors.primary.withValues(alpha: 0.14),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: SkillOraColors.surfaceAlt,
        selectedColor: SkillOraColors.primary,
        side: const BorderSide(color: SkillOraColors.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SkillOraRadii.pill),
        ),
        labelStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: SkillOraColors.textPrimary,
        ),
        secondaryLabelStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: SkillOraColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SkillOraRadii.xl),
          side: const BorderSide(color: SkillOraColors.border),
        ),
      ),
    );
  }
}

String formatMinutesCompact(int totalMinutes) {
  if (totalMinutes <= 0) return '0m';
  final h = totalMinutes ~/ 60;
  final m = totalMinutes % 60;
  if (h > 0 && m > 0) return '${h}h ${m}m';
  if (h > 0) return '${h}h';
  return '${m}m';
}
