import 'package:flutter/material.dart';
import 'tokens.dart';

abstract final class AppTheme {
  static ThemeData build({Color? sectionAccent}) {
    final secondary = sectionAccent ?? Tokens.orangeDeep;
    final colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: Tokens.orange,
      onPrimary: Tokens.parchment,
      secondary: secondary,
      onSecondary: Tokens.parchment,
      surface: Tokens.parchment,
      onSurface: Tokens.warmCharcoal,
      surfaceContainerHighest: Tokens.parchmentDim,
      onSurfaceVariant: Tokens.warmCharcoalMuted,
      error: const Color(0xFFB3261E),
      onError: Tokens.parchment,
    );

    final textTheme = const TextTheme(
      displayLarge: TextStyle(
        fontFamily: 'Fraunces',
        fontSize: 48,
        fontWeight: FontWeight.w700,
        height: 1.1,
      ),
      displayMedium: TextStyle(
        fontFamily: 'Fraunces',
        fontSize: 36,
        fontWeight: FontWeight.w700,
        height: 1.15,
      ),
      headlineLarge: TextStyle(
        fontFamily: 'Fraunces',
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 1.2,
      ),
      titleLarge: TextStyle(
        fontFamily: 'Inter',
        fontSize: 22,
        fontWeight: FontWeight.w500,
      ),
      bodyLarge: TextStyle(fontFamily: 'Inter', fontSize: 18, height: 1.4),
      bodyMedium: TextStyle(fontFamily: 'Inter', fontSize: 16, height: 1.4),
      labelLarge: TextStyle(
        fontFamily: 'Inter',
        fontSize: 16,
        fontWeight: FontWeight.w500,
      ),
    ).apply(bodyColor: Tokens.warmCharcoal, displayColor: Tokens.warmCharcoal);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: Tokens.parchment,
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      cardTheme: CardThemeData(
        color: Tokens.parchment,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Tokens.cardRadius),
        ),
      ),
    );
  }
}
