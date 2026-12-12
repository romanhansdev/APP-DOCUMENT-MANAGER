import 'package:flutter/material.dart';

import 'marca.dart';

/// Tema global navy/naranja de la app. Está aparte para que los tests de
/// diseño pinten las pantallas con el mismo tema que la app real.
ThemeData temaDocumentManager() {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: Marca.navy,
    brightness: Brightness.light,
  ).copyWith(
    primary: Marca.navy,
    onPrimary: Colors.white,
    secondary: Marca.naranja,
    onSecondary: Colors.white,
    tertiary: Marca.naranja,
    surface: Colors.white,
    onSurface: Marca.tinta,
    error: Marca.error,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: const Color(0xFFF3F4F9),
    canvasColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: Marca.navy,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: Marca.tinta,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: Marca.linea),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: Marca.navy,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(64, 48),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Marca.navy,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 48),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Marca.navy,
        minimumSize: const Size(64, 48),
        side: const BorderSide(color: Marca.linea),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: Marca.navy),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: Marca.naranja,
      foregroundColor: Colors.white,
    ),
    progressIndicatorTheme:
        const ProgressIndicatorThemeData(color: Marca.naranja),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Marca.navy,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
      ),
      side: const BorderSide(color: Marca.linea),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFE1E4EE)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFE1E4EE)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(
          color: Marca.naranja,
          width: 1.5,
        ),
      ),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
      ),
      headerBackgroundColor: const Color(0xFF1F2E4D),
      headerForegroundColor: Colors.white,
      dividerColor: const Color(0xFFE1E4EE),
      weekdayStyle: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: Color(0xFF6B7084),
      ),
      dayStyle: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      yearStyle: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      dayForegroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return const Color(0xFFB9BDCB);
        }
        if (states.contains(WidgetState.selected)) {
          return Colors.white;
        }
        return const Color(0xFF1B1D2E);
      }),
      dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const Color(0xFF1F2E4D);
        }
        return null;
      }),
      todayForegroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return Colors.white;
        }
        return const Color(0xFF1F2E4D);
      }),
      todayBackgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const Color(0xFF1F2E4D);
        }
        return const Color(0xFFFDEBDC);
      }),
      yearForegroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return Colors.white;
        }
        return const Color(0xFF1B1D2E);
      }),
      yearBackgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const Color(0xFF1F2E4D);
        }
        return null;
      }),
      cancelButtonStyle: TextButton.styleFrom(
        foregroundColor: const Color(0xFF6B7084),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
      confirmButtonStyle: TextButton.styleFrom(
        foregroundColor: const Color(0xFF1F2E4D),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
  );
}
