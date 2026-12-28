import 'package:flutter/painting.dart';

import 'app_palette.dart';

/// Theme V1, taken from the FIELD SERVICE logo:
/// Deep Navy (#0E214D) -> Ocean Teal (#0F6270) -> Emerald Growth (#08A878).
///
/// LOCKED. Do not change a value here: a changed colour belongs in a later palette.
/// `test/design_system/theme_versions_test.dart` fails when a value differs.
const AppPalette paletteV1 = AppPalette(
  // Brand
  primary: Color(0xFF0E214D), // Deep Navy
  primaryDark: Color(0xFF081533), // Midnight Navy (navigation surfaces)
  primaryLight: Color(0xFF1A3A73),
  teal: Color(0xFF0F6270), // Ocean Teal
  tealLight: Color(0xFFE0F2F4),
  accent: Color(0xFF08A878), // Emerald (growth arrow)
  accentBright: Color(0xFF0FC283),
  accentDark: Color(0xFF06825D),
  accentLight: Color(0xFFE6F7F1),

  // Neutrals
  white: Color(0xFFFFFFFF),
  black: Color(0xFF000000),
  transparent: Color(0x00000000),

  // Surfaces
  background: Color(0xFFF4F8FA),
  backgroundAlt: Color(0xFFEAF2F5),
  surface: Color(0xFFFFFFFF),
  surfaceAlt: Color(0xFFF8FAFC),
  skeleton: Color(0xFFE8EEF3),
  brandSurface: Color(0xFF0E214D),
  heroSurface: Color(0xFF0E214D),
  usesGradients: true,

  // Text
  textPrimary: Color(0xFF0E214D),
  textDark: Color(0xFF1E293B),
  textSecondary: Color(0xFF64748B),
  textLight: Color(0xFFFFFFFF),
  textHint: Color(0xFF94A3B8),
  textOnDarkMuted: Color(0xB3FFFFFF), // 70% white on navy
  // Borders
  border: Color(0xFFCBD5E1),
  borderLight: Color(0xFFE2E8F0),
  grey500: Color(0xFF64748B),

  // Status
  success: Color(0xFF08A878),
  successDark: Color(0xFF06825D),
  successLight: Color(0xFFE6F7F1),
  warning: Color(0xFFF59E0B),
  warningDark: Color(0xFFB45309),
  warningLight: Color(0xFFFEF3C7),
  error: Color(0xFFDC2626),
  errorDark: Color(0xFFB91C1C),
  errorLight: Color(0xFFFEE2E2),
  errorOnDark: Color(0xFFFCA5A5), // readable red on navy
  info: Color(0xFF0284C7),
  infoLight: Color(0xFFE0F2FE),

  // Shadows and overlays
  shadow: Color(0x0D0E214D),
  shadowStrong: Color(0x1A0E214D),
  scrim: Color(0x730E214D),

  // Translucent layers on the navy brand surfaces (welcome, auth, navigation)
  surfaceOnDark: Color(0x14FFFFFF), // 8% white
  hoverOnDark: Color(0x0FFFFFFF), // 6% white
  borderOnDark: Color(0x29FFFFFF), // 16% white
  chipOnDark: Color(0x2EFFFFFF), // 18% white
  chipOnDarkShade: Color(0x2E000000), // 18% black
  ringOnDark: Color(0x3DFFFFFF), // 24% white
  trackOnDark: Color(0x22FFFFFF),

  // Launch screen (3D logo stage)
  splashGlow: Color(0xFF14456A),
  extrusionNear: Color(0xFF0B5C5A),
  extrusionFar: Color(0xFF041026),
  orbit: Color(0xFF7FD8E6),
  mint: Color(0xFFBFF3E0),
  highlight: Color(0x8CFFFFFF),
  highlightClear: Color(0x00FFFFFF),
);
