import 'package:flutter/material.dart';

import '../foundations/lumie_colors.dart';
import '../foundations/lumie_shapes.dart';
import '../foundations/lumie_spacing.dart';
import '../foundations/lumie_typography.dart';

/// Central Material theme for the Lumie night visual system.
abstract final class LumieTheme {
  static const _scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: LumieColors.starlight,
    onPrimary: LumieColors.night,
    primaryContainer: LumieColors.raisedPurple,
    onPrimaryContainer: LumieColors.moonlight,
    secondary: LumieColors.lavender,
    onSecondary: LumieColors.night,
    secondaryContainer: LumieColors.raisedPurple,
    onSecondaryContainer: LumieColors.moonlight,
    tertiary: LumieColors.softPeach,
    onTertiary: LumieColors.night,
    tertiaryContainer: LumieColors.softMint,
    onTertiaryContainer: LumieColors.night,
    error: LumieColors.danger,
    onError: LumieColors.onDanger,
    errorContainer: LumieColors.onDanger,
    onErrorContainer: LumieColors.danger,
    surface: LumieColors.surface,
    onSurface: LumieColors.moonlight,
    surfaceContainerLowest: LumieColors.night,
    surfaceContainerLow: LumieColors.surface,
    surfaceContainer: LumieColors.surface,
    surfaceContainerHigh: LumieColors.raisedPurple,
    surfaceContainerHighest: LumieColors.raisedPurple,
    onSurfaceVariant: LumieColors.lavender,
    outline: LumieColors.lavender,
    outlineVariant: LumieColors.raisedPurple,
    shadow: Colors.black,
    scrim: Colors.black,
    inverseSurface: LumieColors.moonlight,
    onInverseSurface: LumieColors.night,
    inversePrimary: LumieColors.raisedPurple,
  );

  static ThemeData get night {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: _scheme,
      scaffoldBackgroundColor: LumieColors.night,
      canvasColor: LumieColors.night,
      fontFamily: LumieTypography.bodyFamily,
      textTheme: LumieTypography.textTheme,
      iconTheme: const IconThemeData(color: LumieColors.lavender),
      dividerColor: LumieColors.raisedPurple,
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: LumieColors.night,
        foregroundColor: LumieColors.moonlight,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: LumieTypography.title,
        iconTheme: IconThemeData(color: LumieColors.lavender),
      ),
      cardTheme: const CardThemeData(
        color: LumieColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: LumieShapes.cardBorderRadius,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(0, LumieShapes.controlHeight),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: LumieSpacing.x6),
          ),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.disabled)
                ? LumieColors.raisedPurple
                : LumieColors.starlight;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.disabled)
                ? LumieColors.moonlight.withValues(alpha: 0.62)
                : LumieColors.night;
          }),
          textStyle: const WidgetStatePropertyAll(LumieTypography.action),
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: LumieShapes.controlBorderRadius,
            ),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(0, LumieShapes.controlHeight),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: LumieSpacing.x6),
          ),
          foregroundColor: const WidgetStatePropertyAll(LumieColors.lavender),
          textStyle: const WidgetStatePropertyAll(LumieTypography.action),
          side: const WidgetStatePropertyAll(
            BorderSide(color: LumieColors.lavender),
          ),
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: LumieShapes.controlBorderRadius,
            ),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(0, LumieShapes.labelTarget),
          ),
          foregroundColor: const WidgetStatePropertyAll(LumieColors.lavender),
          textStyle: const WidgetStatePropertyAll(LumieTypography.action),
          shape: const WidgetStatePropertyAll(LumieShapes.pillBorder),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size.square(LumieShapes.labelTarget),
          ),
          foregroundColor: const WidgetStatePropertyAll(LumieColors.lavender),
          shape: const WidgetStatePropertyAll(LumieShapes.pillBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: LumieColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: LumieSpacing.x4,
          vertical: LumieSpacing.x3,
        ),
        labelStyle: LumieTypography.label.copyWith(
          color: LumieColors.moonlight,
        ),
        hintStyle: LumieTypography.body.copyWith(
          color: LumieColors.moonlight.withValues(alpha: 0.64),
        ),
        border: _inputBorder(LumieColors.raisedPurple),
        enabledBorder: _inputBorder(LumieColors.raisedPurple),
        focusedBorder: _inputBorder(LumieColors.lavender, width: 2),
        errorBorder: _inputBorder(LumieColors.danger),
        focusedErrorBorder: _inputBorder(LumieColors.danger, width: 2),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: LumieColors.surface,
        selectedColor: LumieColors.raisedPurple,
        disabledColor: LumieColors.surface,
        labelStyle: LumieTypography.label.copyWith(
          color: LumieColors.moonlight,
        ),
        secondaryLabelStyle: LumieTypography.label.copyWith(
          color: LumieColors.moonlight,
        ),
        side: const BorderSide(color: LumieColors.raisedPurple),
        shape: LumieShapes.pillBorder,
        padding: const EdgeInsets.symmetric(horizontal: LumieSpacing.x3),
        showCheckmark: true,
        checkmarkColor: LumieColors.moonlight,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        backgroundColor: LumieColors.surface,
        indicatorColor: LumieColors.raisedPurple,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          return IconThemeData(
            color: states.contains(WidgetState.selected)
                ? LumieColors.starlight
                : LumieColors.moonlight.withValues(alpha: 0.68),
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          return LumieTypography.label.copyWith(
            color: states.contains(WidgetState.selected)
                ? LumieColors.moonlight
                : LumieColors.moonlight.withValues(alpha: 0.68),
          );
        }),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: LumieColors.surface,
        selectedItemColor: LumieColors.starlight,
        unselectedItemColor: LumieColors.moonlight.withValues(alpha: 0.68),
        selectedLabelStyle: LumieTypography.label,
        unselectedLabelStyle: LumieTypography.label,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: LumieColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: LumieShapes.cardBorderRadius,
        ),
        titleTextStyle: LumieTypography.title,
        contentTextStyle: LumieTypography.body,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: LumieColors.raisedPurple,
        contentTextStyle: LumieTypography.body,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(
          borderRadius: LumieShapes.controlBorderRadius,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: LumieColors.lavender,
        linearTrackColor: LumieColors.night,
        circularTrackColor: LumieColors.raisedPurple,
      ),
      dividerTheme: const DividerThemeData(
        color: LumieColors.raisedPurple,
        thickness: 1,
        space: LumieSpacing.x6,
      ),
    );
  }

  static OutlineInputBorder _inputBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: LumieShapes.controlBorderRadius,
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
