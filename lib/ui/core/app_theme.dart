import 'package:flutter/material.dart';

/// Blue & White (with oceanic slate Dark Mode) palette harmonized with Skill Ora.
class SkillOraColors {
  static bool isDark = false;

  // Soft Claymorphism Canvas & Surfaces
  static Color get bg =>
      isDark ? const Color(0xFF0B1322) : const Color(0xFFECF3FC);
  static Color get clayCanvas =>
      isDark ? const Color(0xFF0B1322) : const Color(0xFFECF3FC);
  static Color get claySurface =>
      isDark ? const Color(0xFF152238) : const Color(0xFFF9FCFF);
  static Color get clayTrack =>
      isDark ? const Color(0xFF1C2C46) : const Color(0xFFDDE9F8);
  static Color get clayShadow =>
      isDark ? const Color(0xFF030710) : const Color(0xFF9BB6DA);
  static Color get surface =>
      isDark ? const Color(0xFF152238) : const Color(0xFFFFFFFF);
  static Color get surfaceAlt =>
      isDark ? const Color(0xFF1C2D47) : const Color(0xFFF2F7FD);
  static Color get border =>
      isDark ? const Color(0xFF283D5E) : const Color(0xFFD8E6F7);

  // Ocean Blue Brand Accent (matched to Logo.png)
  static Color get primary =>
      isDark ? const Color(0xFF3B9CF4) : const Color(0xFF258BE6);
  static Color get primarySoft =>
      isDark ? const Color(0xFF183052) : const Color(0xFFE6F2FD);
  static Color get primaryMuted =>
      isDark ? const Color(0xFF284D80) : const Color(0xFFB5D9FA);

  // Complementary Blues
  static Color get secondary =>
      isDark ? const Color(0xFF38BDF8) : const Color(0xFF1A6EC4);
  static Color get success =>
      isDark ? const Color(0xFF3B9CF4) : const Color(0xFF258BE6);
  static Color get warning =>
      isDark ? const Color(0xFF60A5FA) : const Color(0xFF1E40AF);
  static Color get danger =>
      isDark ? const Color(0xFFF87171) : const Color(0xFF132642);

  // Crisp Typography
  static Color get textPrimary =>
      isDark ? const Color(0xFFF1F6FE) : const Color(0xFF132642);
  static Color get textSecondary =>
      isDark ? const Color(0xFFA3B8D4) : const Color(0xFF4D6485);
  static Color get textTertiary =>
      isDark ? const Color(0xFF7289A8) : const Color(0xFF7E94B2);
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
  static ThemeData lightTheme() => _buildTheme(dark: false);

  static ThemeData darkTheme() => _buildTheme(dark: true);

  static ThemeData _buildTheme({required bool dark}) {
    final bgColor = dark ? const Color(0xFF0B1322) : const Color(0xFFECF3FC);
    final surfaceColor =
        dark ? const Color(0xFF152238) : const Color(0xFFFFFFFF);
    final surfaceAltColor =
        dark ? const Color(0xFF1C2D47) : const Color(0xFFF2F7FD);
    final claySurfaceColor =
        dark ? const Color(0xFF152238) : const Color(0xFFF9FCFF);
    final borderColor =
        dark ? const Color(0xFF283D5E) : const Color(0xFFD8E6F7);
    final primaryColor =
        dark ? const Color(0xFF3B9CF4) : const Color(0xFF258BE6);
    final secondaryColor =
        dark ? const Color(0xFF38BDF8) : const Color(0xFF1A6EC4);
    final dangerColor =
        dark ? const Color(0xFFF87171) : const Color(0xFF132642);
    final textPrimaryColor =
        dark ? const Color(0xFFF1F6FE) : const Color(0xFF132642);
    final textSecondaryColor =
        dark ? const Color(0xFFA3B8D4) : const Color(0xFF4D6485);
    final textTertiaryColor =
        dark ? const Color(0xFF7289A8) : const Color(0xFF7E94B2);

    final scheme = dark
        ? ColorScheme.dark(
            primary: primaryColor,
            secondary: secondaryColor,
            surface: surfaceColor,
            error: dangerColor,
            onPrimary: Colors.white,
            onSecondary: Colors.white,
            onSurface: textPrimaryColor,
          )
        : ColorScheme.light(
            primary: primaryColor,
            secondary: secondaryColor,
            surface: surfaceColor,
            error: dangerColor,
            onPrimary: Colors.white,
            onSecondary: Colors.white,
            onSurface: textPrimaryColor,
          );

    const tabular = [FontFeature.tabularFigures()];

    return ThemeData(
      useMaterial3: true,
      brightness: dark ? Brightness.dark : Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: bgColor,
      splashColor: primaryColor.withValues(alpha: 0.08),
      highlightColor: Colors.transparent,
      textTheme: TextTheme(
        displaySmall: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.7,
          height: 1.15,
          fontFeatures: tabular,
          color: textPrimaryColor,
        ),
        headlineSmall: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          height: 1.2,
          color: textPrimaryColor,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.1,
          height: 1.3,
          color: textPrimaryColor,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          height: 1.5,
          color: textPrimaryColor,
        ),
        bodySmall: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w400,
          height: 1.4,
          color: textSecondaryColor,
        ),
        labelSmall: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
          color: textTertiaryColor,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: bgColor,
        foregroundColor: textPrimaryColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
          color: textPrimaryColor,
        ),
      ),
      cardTheme: CardThemeData(
        color: claySurfaceColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: dark
                ? const Color(0xFF2D4367).withValues(alpha: 0.85)
                : Colors.white.withValues(alpha: 0.9),
            width: 1.5,
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: borderColor,
        thickness: 1,
        space: 1,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return primaryColor;
            }
            return surfaceAltColor;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return Colors.white;
            }
            return textPrimaryColor;
          }),
          side: WidgetStateProperty.all(
            BorderSide(color: borderColor),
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
        fillColor: surfaceAltColor,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: TextStyle(color: textSecondaryColor),
        hintStyle: TextStyle(color: textTertiaryColor),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SkillOraRadii.md),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SkillOraRadii.md),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SkillOraRadii.md),
          borderSide: BorderSide(color: primaryColor, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primaryColor,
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
          foregroundColor: primaryColor,
          backgroundColor: surfaceColor,
          side: BorderSide(color: borderColor, width: 1.2),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SkillOraRadii.md),
          ),
          minimumSize: const Size(48, 46),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryColor,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return primaryColor;
          }
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(Colors.white),
        side: BorderSide(color: textSecondaryColor, width: 1.5),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return textSecondaryColor;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return primaryColor;
          }
          return surfaceAltColor;
        }),
        trackOutlineColor: WidgetStateProperty.all(borderColor),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: primaryColor,
        inactiveTrackColor: surfaceAltColor,
        thumbColor: primaryColor,
        overlayColor: primaryColor.withValues(alpha: 0.14),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceAltColor,
        selectedColor: primaryColor,
        side: BorderSide(color: borderColor),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SkillOraRadii.pill),
        ),
        labelStyle: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: textPrimaryColor,
        ),
        secondaryLabelStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SkillOraRadii.xl),
          side: BorderSide(color: borderColor),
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
