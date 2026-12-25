import 'package:flutter/material.dart';
import '../models/quran_models.dart';

/// ألوان التطبيق عالية التباين (أخضر داكن + كريمي/أبيض/داكن) لكبار السن
class AppPalette {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.text,
    required this.secondaryText,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.border,
  });

  final Color background;
  final Color surface;
  final Color text;
  final Color secondaryText;
  final Color primary;
  final Color onPrimary;
  final Color accent;
  final Color border;

  static const AppPalette cream = AppPalette(
    background: Color(0xFFFBF7EE),
    surface: Color(0xFFF2EBDC),
    text: Color(0xFF1A241E),
    secondaryText: Color(0xFF3E4D44),
    primary: Color(0xFF1B4332),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFF2D6A4F),
    border: Color(0xFFB7B09E),
  );

  static const AppPalette white = AppPalette(
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFF3F6F4),
    text: Color(0xFF111814),
    secondaryText: Color(0xFF37423B),
    primary: Color(0xFF1B4332),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFF2D6A4F),
    border: Color(0xFF9EA8A2),
  );

  static const AppPalette dark = AppPalette(
    background: Color(0xFF121A15),
    surface: Color(0xFF1D2922),
    text: Color(0xFFF5F1E6),
    secondaryText: Color(0xFFC9C4B6),
    primary: Color(0xFF40916C),
    onPrimary: Color(0xFF0B130E),
    accent: Color(0xFF74C69D),
    border: Color(0xFF4A5B50),
  );

  static AppPalette of(ReadingBackground bg) {
    switch (bg) {
      case ReadingBackground.cream:
        return cream;
      case ReadingBackground.white:
        return white;
      case ReadingBackground.dark:
        return dark;
    }
  }
}

ThemeData buildAppTheme(ReadingBackground bg) {
  final p = AppPalette.of(bg);
  final isDark = bg == ReadingBackground.dark;
  final scheme = ColorScheme(
    brightness: isDark ? Brightness.dark : Brightness.light,
    primary: p.primary,
    onPrimary: p.onPrimary,
    secondary: p.accent,
    onSecondary: p.onPrimary,
    error: isDark ? const Color(0xFFFF8A80) : const Color(0xFF9B1C1C),
    onError: isDark ? const Color(0xFF1A0000) : const Color(0xFFFFFFFF),
    surface: p.surface,
    onSurface: p.text,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.background,
    // بدون حركات زخرفية أو انتقالات مشتتة
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: _NoTransitionBuilder(),
        TargetPlatform.iOS: _NoTransitionBuilder(),
        TargetPlatform.linux: _NoTransitionBuilder(),
        TargetPlatform.windows: _NoTransitionBuilder(),
        TargetPlatform.macOS: _NoTransitionBuilder(),
      },
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: p.primary,
      foregroundColor: p.onPrimary,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: p.onPrimary,
        fontSize: 24,
        fontWeight: FontWeight.w700,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(72),
        backgroundColor: p.primary,
        foregroundColor: p.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(72),
        foregroundColor: p.text,
        side: BorderSide(color: p.primary, width: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
      ),
    ),
    dividerTheme: DividerThemeData(color: p.border, thickness: 1),
  );
}

class _NoTransitionBuilder extends PageTransitionsBuilder {
  const _NoTransitionBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) =>
      child;
}
