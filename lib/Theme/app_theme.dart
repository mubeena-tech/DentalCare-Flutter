import 'package:flutter/material.dart';

/// Calm clinic palette: deep teal, warm amber highlight, soft mint ground.
class AppColors {
  static const Color primary = Color(0xFF0E6F68);
  static const Color primaryDark = Color(0xFF0A4E4A);
  static const Color accent = Color(0xFFE9A23B);
  static const Color background = Color(0xFFF3F7F5);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF122B29);
  static const Color muted = Color(0xFF5F7875);
  static const Color line = Color(0xFFDDE8E5);
  static const Color softPrimary = Color(0xFFE3F1EE);
  static const Color midPrimary = Color(0xFF9BCBC5);
  static const Color softAmber = Color(0xFFFBEFD9);

  // Today's appointments board
  static const Color board = Color(0xFF0E2A28);
  static const Color boardHeader = Color(0xFF7FB5AE);
  static const Color boardTime = Color(0xFFF4BC5A);
  static const Color boardDone = Color(0xFF7ED7A5);
  static const Color boardMissed = Color(0xFFF09A8A);
}

class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(seedColor: AppColors.primary);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
    );
  }
}
