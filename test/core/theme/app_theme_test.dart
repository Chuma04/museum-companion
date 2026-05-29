import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livingstone_museum/core/theme/app_theme.dart';
import 'package:livingstone_museum/core/theme/tokens.dart';

void main() {
  group('AppTheme', () {
    test('base theme uses brand orange primary and parchment surface', () {
      final theme = AppTheme.build();
      expect(theme.colorScheme.primary, equals(Tokens.orange));
      expect(theme.colorScheme.surface, equals(Tokens.parchment));
      expect(theme.colorScheme.onSurface, equals(Tokens.warmCharcoal));
    });

    test('per-section accent overrides only the secondary swatch', () {
      const accent = Color(0xFF5A7A2F); // plant-diversity olive
      final theme = AppTheme.build(sectionAccent: accent);
      expect(theme.colorScheme.primary, equals(Tokens.orange));
      expect(theme.colorScheme.secondary, equals(accent));
    });

    test('typography uses Fraunces for display and Inter for body', () {
      final theme = AppTheme.build();
      expect(theme.textTheme.displayLarge?.fontFamily, equals('Fraunces'));
      expect(theme.textTheme.bodyLarge?.fontFamily, equals('Inter'));
    });
  });
}
