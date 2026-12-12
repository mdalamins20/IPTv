import 'package:flutter/material.dart';

abstract final class Tally {
  static const live = Color(0xFFFF3B4E);
  static const liveLight = Color(0xFFE5253A);

  static Color of(Brightness brightness) =>
      brightness == Brightness.dark ? live : liveLight;
}

abstract final class InkColors {
  static const darkInk = Color(0xFF0D1220);
  static const lightInk = Color(0xFFF4F6FB);

  // Player-only colors: video canvas and permitted control scrim.
  static const playerCanvas = Color(0xFF000000);
  static const playerScrim = Color(0xB3000000);
  static const playerOnOverlay = Color(0xFFE9EDF7);
  static const playerOnOverlayMuted = Color(0xB8E9EDF7);
  static const playerButtonSurface = Color(0x660D1220);
  static const playerTransparent = Color(0x00000000);
}

const darkScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFF7C9CFF),
  onPrimary: Color(0xFF0D1220),
  secondary: Color(0xFF7C9CFF),
  onSecondary: Color(0xFF0D1220),
  error: Color(0xFFFF3B4E),
  onError: Colors.white,
  surface: Color(0xFF141B2E),
  onSurface: Color(0xFFE9EDF7),
  onSurfaceVariant: Color(0xFF8C97B5),
  surfaceContainerHigh: Color(0xFF1C2540),
  outlineVariant: Color(0xFF2B3656),
);

const lightScheme = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF3F5FE0),
  onPrimary: Colors.white,
  secondary: Color(0xFF3F5FE0),
  onSecondary: Colors.white,
  error: Color(0xFFE5253A),
  onError: Colors.white,
  surface: Color(0xFFFFFFFF),
  onSurface: Color(0xFF121829),
  onSurfaceVariant: Color(0xFF5B6683),
  surfaceContainerHigh: Color(0xFFE9EDF6),
  outlineVariant: Color(0xFFD5DBEA),
);

abstract final class Spacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

abstract final class Radii {
  static const double card = 12;
  static const double search = 12;
  static const double sheet = 20;
  static const double chip = 999;
}

abstract final class Motion {
  static const fast = Duration(milliseconds: 120);
  static const hover = Duration(milliseconds: 140);
  static const controlsIn = Duration(milliseconds: 150);
  static const standard = Duration(milliseconds: 200);
  static const controlsOut = Duration(milliseconds: 250);
  static const tallyPulse = Duration(milliseconds: 1600);
  static const shimmerSweep = Duration(milliseconds: 1200);
  static const curve = Curves.easeOutCubic;
}
