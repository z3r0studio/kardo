import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

ThemeData buildLightAppTheme() {
  const accent = Color(0xFF2F64FF);
  const canvas = Color(0xFFF2F6FF);
  const card = Color(0xFFFFFFFF);
  const ink = Color(0xFF0F1D36);
  const muted = Color(0xFF576A8B);
  const subtleSurface = Color(0xFFEFF4FF);
  const divider = Color(0xFFCAD8F4);

  final scheme =
      ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.light,
        surface: card,
      ).copyWith(
        primary: accent,
        secondary: const Color(0xFF3553FF),
        tertiary: const Color(0xFF2A2FD1),
        primaryContainer: const Color(0xFFDCE6FF),
        secondaryContainer: const Color(0xFFDCE6FF),
        onSecondaryContainer: accent,
      );

  return _buildTheme(
    colorScheme: scheme,
    scaffoldBackground: canvas,
    cardColor: card,
    bodyColor: ink,
    displayColor: ink,
    borderColor: divider,
    surfaceTintColor: Colors.transparent,
    colors: const KardoThemeColors(
      splashBackground: Color(0xFFECF2FF),
      mutedText: muted,
      subtleSurface: subtleSurface,
      warningSurface: Color(0xFFEEF4FF),
      successSurface: Color(0xFFEAF7F1),
      imageFallback: Color(0xFFE8F0FF),
    ),
  );
}

ThemeData buildDarkAppTheme() {
  const accent = Color(0xFF5B83FF);
  const canvas = Color(0xFF03060C);
  const card = Color(0xFF0B111B);
  const ink = Color(0xFFF7FAFF);
  const muted = Color(0xFF97A4BD);
  const subtleSurface = Color(0xFF101826);
  const divider = Color(0xFF1A263A);

  final scheme =
      ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.dark,
        surface: card,
      ).copyWith(
        primary: accent,
        secondary: const Color(0xFF7290FF),
        tertiary: const Color(0xFF5D56FF),
        primaryContainer: const Color(0xFF1D2F59),
        secondaryContainer: const Color(0xFF18253E),
        onSecondaryContainer: const Color(0xFFE3EBFF),
      );

  return _buildTheme(
    colorScheme: scheme,
    scaffoldBackground: canvas,
    cardColor: card,
    bodyColor: ink,
    displayColor: ink,
    borderColor: divider,
    surfaceTintColor: Colors.transparent,
    colors: const KardoThemeColors(
      splashBackground: Color(0xFF02050B),
      mutedText: muted,
      subtleSurface: subtleSurface,
      warningSurface: Color(0xFF101A2A),
      successSurface: Color(0xFF0E1A20),
      imageFallback: Color(0xFF0F1726),
    ),
  );
}

ThemeData _buildTheme({
  required ColorScheme colorScheme,
  required Color scaffoldBackground,
  required Color cardColor,
  required Color bodyColor,
  required Color displayColor,
  required Color borderColor,
  required Color surfaceTintColor,
  required KardoThemeColors colors,
}) {
  final isDark = colorScheme.brightness == Brightness.dark;
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: scaffoldBackground,
  );
  final textTheme = _buildKardoTextTheme(
    base.textTheme,
  ).apply(bodyColor: bodyColor, displayColor: displayColor);

  return base.copyWith(
    textTheme: textTheme,
    extensions: <ThemeExtension<dynamic>>[colors],
    cardTheme: CardThemeData(
      color: cardColor,
      elevation: 0,
      surfaceTintColor: surfaceTintColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: borderColor),
      ),
    ),
    appBarTheme: AppBarTheme(
      centerTitle: false,
      backgroundColor: scaffoldBackground,
      foregroundColor: bodyColor,
      elevation: 0,
      surfaceTintColor: surfaceTintColor,
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: colorScheme.primary.withValues(alpha: 0.35),
        disabledForegroundColor: Colors.white.withValues(alpha: 0.85),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: colorScheme.primary,
        side: BorderSide(
          color: colorScheme.primary.withValues(alpha: isDark ? 0.42 : 0.34),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: colorScheme.primary,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: cardColor,
      surfaceTintColor: surfaceTintColor,
      indicatorColor: colorScheme.primary.withValues(
        alpha: isDark ? 0.26 : 0.20,
      ),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final color = states.contains(WidgetState.selected)
            ? colorScheme.primary
            : colors.mutedText;
        return IconThemeData(color: color);
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final color = states.contains(WidgetState.selected)
            ? colorScheme.primary
            : colors.mutedText;
        return TextStyle(
          color: color,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
        );
      }),
    ),
    dividerTheme: DividerThemeData(color: borderColor, thickness: 1, space: 1),
  );
}

TextTheme _buildKardoTextTheme(TextTheme base) {
  final plusJakarta = GoogleFonts.plusJakartaSansTextTheme(base);

  return plusJakarta.copyWith(
    headlineLarge: plusJakarta.headlineLarge?.copyWith(
      fontSize: 30,
      height: 1.06,
      fontWeight: FontWeight.w800,
      letterSpacing: -1.0,
    ),
    headlineMedium: plusJakarta.headlineMedium?.copyWith(
      fontSize: 26,
      height: 1.08,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.8,
    ),
    headlineSmall: plusJakarta.headlineSmall?.copyWith(
      fontSize: 22,
      height: 1.12,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.5,
    ),
    titleLarge: plusJakarta.titleLarge?.copyWith(
      fontSize: 20,
      height: 1.14,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.3,
    ),
    titleMedium: plusJakarta.titleMedium?.copyWith(
      fontSize: 18,
      height: 1.18,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.2,
    ),
    titleSmall: plusJakarta.titleSmall?.copyWith(
      fontSize: 16,
      height: 1.2,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.1,
    ),
    bodyLarge: plusJakarta.bodyLarge?.copyWith(
      fontSize: 15,
      height: 1.42,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.05,
    ),
    bodyMedium: plusJakarta.bodyMedium?.copyWith(
      fontSize: 14,
      height: 1.42,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.02,
    ),
    bodySmall: plusJakarta.bodySmall?.copyWith(
      fontSize: 13,
      height: 1.38,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
    ),
    labelLarge: plusJakarta.labelLarge?.copyWith(
      fontSize: 15,
      height: 1.1,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.05,
    ),
    labelMedium: plusJakarta.labelMedium?.copyWith(
      fontSize: 13,
      height: 1.1,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
    ),
    labelSmall: plusJakarta.labelSmall?.copyWith(
      fontSize: 12,
      height: 1.1,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
    ),
  );
}

@immutable
class KardoThemeColors extends ThemeExtension<KardoThemeColors> {
  const KardoThemeColors({
    required this.splashBackground,
    required this.mutedText,
    required this.subtleSurface,
    required this.warningSurface,
    required this.successSurface,
    required this.imageFallback,
  });

  final Color splashBackground;
  final Color mutedText;
  final Color subtleSurface;
  final Color warningSurface;
  final Color successSurface;
  final Color imageFallback;

  @override
  KardoThemeColors copyWith({
    Color? splashBackground,
    Color? mutedText,
    Color? subtleSurface,
    Color? warningSurface,
    Color? successSurface,
    Color? imageFallback,
  }) {
    return KardoThemeColors(
      splashBackground: splashBackground ?? this.splashBackground,
      mutedText: mutedText ?? this.mutedText,
      subtleSurface: subtleSurface ?? this.subtleSurface,
      warningSurface: warningSurface ?? this.warningSurface,
      successSurface: successSurface ?? this.successSurface,
      imageFallback: imageFallback ?? this.imageFallback,
    );
  }

  @override
  KardoThemeColors lerp(ThemeExtension<KardoThemeColors>? other, double t) {
    if (other is! KardoThemeColors) {
      return this;
    }

    return KardoThemeColors(
      splashBackground: Color.lerp(
        splashBackground,
        other.splashBackground,
        t,
      )!,
      mutedText: Color.lerp(mutedText, other.mutedText, t)!,
      subtleSurface: Color.lerp(subtleSurface, other.subtleSurface, t)!,
      warningSurface: Color.lerp(warningSurface, other.warningSurface, t)!,
      successSurface: Color.lerp(successSurface, other.successSurface, t)!,
      imageFallback: Color.lerp(imageFallback, other.imageFallback, t)!,
    );
  }
}

extension KardoThemeContext on BuildContext {
  KardoThemeColors get kardoColors =>
      Theme.of(this).extension<KardoThemeColors>()!;
}
