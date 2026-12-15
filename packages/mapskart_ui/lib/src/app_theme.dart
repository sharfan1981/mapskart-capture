import 'package:mapskart_ui/src/pulse_tokens.dart';

import 'package:material_ui/material_ui.dart';

/// The Montserrat family as an app sees it: the font is declared in this
/// package's pubspec, so apps need no `fonts:` block of their own.
const kPulseFontFamily = 'packages/mapskart_ui/Montserrat';

/// Builds the app's dark Mapskart Pulse theme.
ThemeData buildPulseTheme() {
  const scheme = ColorScheme.dark(
    primary: PulseColors.pulseGreen,
    onPrimary: PulseColors.onGreen,
    secondary: PulseColors.leafGreen,
    surface: PulseColors.surface,
    onSurfaceVariant: PulseColors.inkMuted,
    surfaceContainer: PulseColors.surfaceRaised,
    outline: PulseColors.line,
    error: PulseColors.danger,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: kPulseFontFamily,
    scaffoldBackgroundColor: PulseColors.surface,
  );
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(PulseRadius.sm),
    borderSide: const BorderSide(color: PulseColors.line),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: PulseColors.ink,
      displayColor: PulseColors.ink,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: PulseColors.surface,
      hintStyle: const TextStyle(color: PulseColors.inkHint),
      labelStyle: const TextStyle(color: PulseColors.inkMuted, fontSize: 13),
      contentPadding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: PulseColors.pulseGreen, width: 2),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? PulseColors.pulseGreen
            : Colors.transparent,
      ),
      checkColor: const WidgetStatePropertyAll(PulseColors.onGreen),
      side: const BorderSide(color: PulseColors.inkMuted, width: 2),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: PulseColors.surfaceRaised,
      contentTextStyle: TextStyle(
        color: PulseColors.ink,
        fontFamily: kPulseFontFamily,
      ),
      behavior: SnackBarBehavior.floating,
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: PulseColors.pulseGreen,
        minimumSize: const Size(kMinTouchTarget, kMinTouchTarget),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
      ),
    ),
  );
}
