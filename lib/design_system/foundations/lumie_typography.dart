import 'package:flutter/material.dart';

import 'lumie_colors.dart';

/// Typography roles for Lumie.
///
/// Fredoka is reserved for display and title roles. Nunito is used for body,
/// action, and label text so long-form reading remains clear.
abstract final class LumieTypography {
  static const displayFamily = 'Fredoka';
  static const bodyFamily = 'Nunito';

  static const display = TextStyle(
    fontFamily: displayFamily,
    fontSize: 32,
    height: 38 / 32,
    fontWeight: FontWeight.w500,
    color: LumieColors.moonlight,
  );

  static const title = TextStyle(
    fontFamily: displayFamily,
    fontSize: 24,
    height: 30 / 24,
    fontWeight: FontWeight.w500,
    color: LumieColors.moonlight,
  );

  static const body = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
    color: LumieColors.moonlight,
  );

  static const action = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 16,
    height: 20 / 16,
    fontWeight: FontWeight.w600,
  );

  static const label = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w600,
  );

  /// Complete Material mapping. Supporting sizes not specified on the board
  /// inherit the same type families and remain subordinate to the approved
  /// display, title, body, action, and label roles above.
  static const textTheme = TextTheme(
    displayLarge: display,
    displayMedium: display,
    displaySmall: display,
    headlineLarge: title,
    headlineMedium: title,
    headlineSmall: TextStyle(
      fontFamily: displayFamily,
      fontSize: 20,
      height: 26 / 20,
      fontWeight: FontWeight.w500,
      color: LumieColors.moonlight,
    ),
    titleLarge: title,
    titleMedium: TextStyle(
      fontFamily: displayFamily,
      fontSize: 18,
      height: 24 / 18,
      fontWeight: FontWeight.w500,
      color: LumieColors.moonlight,
    ),
    titleSmall: label,
    bodyLarge: body,
    bodyMedium: body,
    bodySmall: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w400,
      color: LumieColors.moonlight,
    ),
    labelLarge: action,
    labelMedium: label,
    labelSmall: TextStyle(
      fontFamily: bodyFamily,
      fontSize: 12,
      height: 16 / 12,
      fontWeight: FontWeight.w600,
      color: LumieColors.moonlight,
    ),
  );
}
