import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

enum AppThemeMode { celestialDark, softPastel }

abstract final class AppTheme {
  static ThemeData celestialDark() {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFFF48FB1),
      onPrimary: Color(0xFF2B0A18),
      primaryContainer: Color(0xFF4A1D35),
      onPrimaryContainer: Color(0xFFFFD8E4),
      secondary: Color(0xFFB39DDB),
      onSecondary: Color(0xFF1F1235),
      secondaryContainer: Color(0xFF332456),
      onSecondaryContainer: Color(0xFFEDE7F6),
      tertiary: Color(0xFF80DEEA),
      onTertiary: Color(0xFF002A30),
      error: Color(0xFFFF8A80),
      onError: Color(0xFF3B0909),
      surface: Color(0xFF131122),
      onSurface: Color(0xFFF3EFFA),
      surfaceContainerHighest: Color(0xFF231F3D),
      onSurfaceVariant: Color(0xFFC5BDD9),
      outline: Color(0xFF4A436B),
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFF0D0B18),
    );

    return base.copyWith(
      textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
        bodyColor: colorScheme.onSurface,
        displayColor: colorScheme.onSurface,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF171429),
        indicatorColor: colorScheme.primary.withValues(alpha: 0.22),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
    );
  }

  static ThemeData softPastel() {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: Color(0xFFD85C8A),
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFFFE1EC),
      onPrimaryContainer: Color(0xFF4F112A),
      secondary: Color(0xFF8B72BE),
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFEEE8FA),
      onSecondaryContainer: Color(0xFF2E1F4F),
      tertiary: Color(0xFF5FA8A3),
      onTertiary: Colors.white,
      error: Color(0xFFD34E5E),
      onError: Colors.white,
      surface: Color(0xFFFFF8FA),
      onSurface: Color(0xFF2D2230),
      surfaceContainerHighest: Color(0xFFF9EBF0),
      onSurfaceVariant: Color(0xFF6E5D6F),
      outline: Color(0xFFE5CFD8),
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFFFFF5F8),
    );

    return base.copyWith(
      textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
        bodyColor: colorScheme.onSurface,
        displayColor: colorScheme.onSurface,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white.withValues(alpha: 0.92),
        indicatorColor: colorScheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
    );
  }
}
