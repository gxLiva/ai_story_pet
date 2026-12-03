import 'package:flutter/material.dart';

/// Semantic color tokens for Lumie's night visual system.
///
/// Feature UI should use [Theme.of] for standard Material roles and these
/// tokens only when a Lumie-specific semantic role is not represented by the
/// Material color scheme.
abstract final class LumieColors {
  static const night = Color(0xFF241C32);
  static const surface = Color(0xFF332840);
  static const raisedPurple = Color(0xFF47365D);
  static const lavender = Color(0xFFB69BE8);
  static const moonlight = Color(0xFFF2EAFA);
  static const starlight = Color(0xFFFFE58C);
  static const softMint = Color(0xFFCDEBDE);
  static const softPeach = Color(0xFFF6D6C9);

  // The reference does not define destructive colors. These provisional
  // accessible tokens keep error behavior centralized until that role is
  // added to the approved visual system.
  static const danger = Color(0xFFFFB4AB);
  static const onDanger = Color(0xFF690005);
}
