import 'package:material_ui/material_ui.dart';

/// Mapskart Pulse design tokens (dark theme, the brand's primary).
abstract final class PulseColors {
  static const pulseGreen = Color(0xFF21D794);
  static const pulseGreenHover = Color(0xFF5BE6B2);
  static const leafGreen = Color(0xFF2BC97A);
  static const fieldGreen = Color(0xFF0E7148);
  static const surface = Color(0xFF06110F);
  static const surfaceRaised = Color(0xFF0C1E1A);
  static const surfaceSelected = Color(0xFF0E2A22);
  static const line = Color(0xFF1E4A3E);
  static const ink = Color(0xFFFFFFFF);
  static const inkMuted = Color(0xFFBEC6C6);
  static const onGreen = Color(0xFF06110F);

  /// Placeholder text: dimmer than ink-muted, still 6:1 on surface.
  static const inkHint = Color(0xFF8A9493);

  /// Status colours used by the field app screens.
  static const warning = Color(0xFFF5B544);
  static const danger = Color(0xFFFF7A6B);
}

abstract final class PulseSpace {
  static const s2 = 8.0;
  static const s3 = 12.0;
  static const s4 = 16.0;
  static const s5 = 20.0;
  static const s6 = 24.0;
  static const s8 = 32.0;
}

abstract final class PulseRadius {
  static const sm = 6.0;
  static const md = 12.0;
  static const lg = 16.0;
}

/// Minimum touch target, per the design's accessibility rules.
const double kMinTouchTarget = 44;
