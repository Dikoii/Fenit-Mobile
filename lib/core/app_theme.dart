import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';

/// Global design system for the Fenit application.
/// Implements the "Pro Graphite" aesthetic with iOS-standard colors.
class AppTheme {
  static const Color background = Colors.black;
  static const Color surface = Color(0xFF1C1C1E);
  static const Color secondarySurface = Color(0xFF2C2C2E);
  static const Color accent = Color(0xFF0A84FF);
  static const Color success = Color(0xFF30D158);
  static const Color error = Color(0xFFFF453A);

  static const Color boardLight = Color(0xFFD3BF9C);
  static const Color boardDark = Color(0xFF866F53);

  static ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: background,
    primaryColor: accent,
    colorScheme: ColorScheme.fromSeed(
      seedColor: accent,
      brightness: Brightness.dark,
      surface: surface,
    ),
    cupertinoOverrideTheme: const CupertinoThemeData(
      primaryColor: accent,
      brightness: Brightness.dark,
    ),
    useMaterial3: true,
    fontFamily: 'Inter',
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      },
    ),
  );
}

/// Global constants and configuration for the application.
class AppConstants {
  static const String defaultFen =
      'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';
  static const String emptyFen = '8/8/8/8/8/8/8/8 w - - 0 1';

  /// The base URL for the chess recognition backend.
  /// For local testing: 'http://localhost:8000/predict/'
  /// For physical device: E.g., http://192.168.1.5:8000/predict/
  static const String apiBaseUrl = 'http://localhost:8000/predict/';
}
