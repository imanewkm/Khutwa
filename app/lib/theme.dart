import 'package:flutter/material.dart';

/// Khutwa's visual identity, taken from tactile paving: raised bars mean "go",
/// raised dots mean "careful". See `brand/` at the root of the repository.
abstract final class Brand {
  static const yellow = Color(0xFFFFC72C);
  static const night = Color(0xFF10243E);

  /// Only for SOS.
  static const red = Color(0xFFC0261C);

  /// Only for practice mode.
  static const practice = Color(0xFF1D56A8);

  static const surface = Color(0xFF223A5A);
  static const line = Color(0xFF7D93B2);
  static const muted = Color(0xFFD3DCE8);

  /// Smallest text and control sizes, for people with low vision.
  static const minText = 18.0;
  static const minTarget = 64.0;
}

ThemeData khutwaTheme() {
  const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(16)));
  const label = TextStyle(
      fontFamily: 'ReadexPro', fontSize: 20, fontWeight: FontWeight.w600);
  OutlineInputBorder field(Color c, double w) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: c, width: w));
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'ReadexPro',
    scaffoldBackgroundColor: Brand.night,
    colorScheme: const ColorScheme.dark(
      primary: Brand.yellow,
      onPrimary: Brand.night,
      secondary: Brand.yellow,
      onSecondary: Brand.night,
      surface: Brand.night,
      onSurface: Colors.white,
      error: Brand.yellow,
      onError: Brand.night,
    ),
    textTheme: const TextTheme(
      bodyLarge: TextStyle(fontSize: 20),
      bodyMedium: TextStyle(fontSize: Brand.minText, height: 1.45),
      bodySmall: TextStyle(fontSize: Brand.minText),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Brand.night,
      foregroundColor: Colors.white,
      toolbarHeight: 72,
      titleTextStyle: TextStyle(
          fontFamily: 'ReadexPro',
          color: Colors.white,
          fontSize: 26,
          fontWeight: FontWeight.w700),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(Brand.minTarget),
        shape: shape,
        textStyle: label,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(Brand.minTarget),
        foregroundColor: Colors.white,
        side: const BorderSide(color: Brand.line, width: 2),
        shape: shape,
        textStyle: label,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
          minimumSize: const Size(0, Brand.minTarget), textStyle: label),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: Brand.yellow,
      inactiveTrackColor: Brand.line,
      thumbColor: Brand.yellow,
      trackHeight: 8,
      thumbShape: RoundSliderThumbShape(enabledThumbRadius: 16),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Brand.night,
      contentPadding: const EdgeInsets.all(20),
      hintStyle: const TextStyle(color: Brand.line),
      errorStyle: const TextStyle(fontSize: Brand.minText, color: Brand.yellow),
      enabledBorder: field(Brand.line, 2),
      focusedBorder: field(Brand.yellow, 3),
      errorBorder: field(Brand.yellow, 2),
      focusedErrorBorder: field(Brand.yellow, 3),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: Colors.white,
      contentTextStyle: TextStyle(
          fontFamily: 'ReadexPro', color: Brand.night, fontSize: Brand.minText),
    ),
  );
}
