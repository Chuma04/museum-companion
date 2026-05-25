import 'package:flutter/material.dart';

/// Design tokens derived from the National Museums Board logo palette —
/// vivid orange against neutral grey on a warm parchment surface.
abstract final class Tokens {
  /// Primary brand colour. Matches the orange used for "NATIONAL MUSEUMS",
  /// the drum, book and vase in the logo.
  static const orange = Color(0xFFE66E13);

  /// A slightly cooler, deeper orange used as the default secondary accent
  /// when no per-section override is supplied.
  static const orangeDeep = Color(0xFFC8581F);

  /// Softened peach-cream — the brand orange dropped to a low-saturation
  /// background tint for use on large interactive surfaces (e.g. PIN keys)
  /// where the full orange would feel too loud.
  static const orangeSoft = Color(0xFFFCE8D5);

  /// Cream surface, kept from the previous palette — pairs well with the
  /// new orange and the warm-charcoal text.
  static const parchment = Color(0xFFFAF4E8);
  static const parchmentDim = Color(0xFFEAE0CC);

  /// Warm dark grey for body text. Same value as before — works on either
  /// the rock-art or the new institutional palette.
  static const warmCharcoal = Color(0xFF2A2522);

  /// Neutral mid-grey for captions and disabled states. Tightened slightly
  /// to match the cooler grey of the figures and "BOARD" text in the logo.
  static const warmCharcoalMuted = Color(0xFF5F5856);

  /// Per-section secondary accents. Each section gets a hue distinct enough
  /// that the gallery feels its own while still siting next to the brand
  /// orange.
  static const accentDavidLivingstone = Color(0xFF8C5A2B); // warm bronze
  static const accentEntomology = Color(0xFFC8581F); // burnt orange
  static const accentEthnography = Color(0xFFB85C3E); // terracotta
  static const accentPlantDiversity = Color(0xFF5A7A2F); // olive leaf
  static const accentSnakesGallery = Color(0xFF7A4A24); // earthy umber

  static const minTouchTarget = 64.0;
  static const screenPadding = 32.0;
  static const cardRadius = 16.0;
}
