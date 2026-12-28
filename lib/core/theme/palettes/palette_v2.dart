import 'package:flutter/painting.dart';

import 'app_palette.dart';
import 'palette_v1.dart';

/// Theme V2: Slate and Royal Blue, flat colours with no gradients.
///
/// A colour that is not listed stays as in V1.
/// Colours that belong together are listed in FOLDER_STRUCTURE.md, section 5.
/// Once V2 has been released, lock it like V1 and put the next change in V3.
final AppPalette paletteV2 = paletteV1.copyWith(
  // Brand
  primary: const Color(0xFF1E293B),
  primaryDark: const Color(0xFF0F172A),
  primaryLight: const Color(0xFF334155),
  teal: const Color(0xFF0F766E),
  tealLight: const Color(0xFFCCFBF1),
  accent: const Color(0xFF2563EB),
  accentBright: const Color(0xFF60A5FA),
  accentDark: const Color(0xFF1D4ED8),
  accentLight: const Color(0xFFDBEAFE),

  // Surfaces
  background: const Color(0xFFF1F5F9),
  backgroundAlt: const Color(0xFFE2E8F0),
  skeleton: const Color(0xFFE2E8F0),
  brandSurface: const Color(0xFF0F172A),
  heroSurface: const Color(0xFF1E3A8A),
  usesGradients: false,

  // Text
  textPrimary: const Color(0xFF1E293B),
  textSecondary: const Color(0xFF475569),
  textHint: const Color(0xFF64748B),

  // Status
  success: const Color(0xFF16A34A),
  successDark: const Color(0xFF166534),
  successLight: const Color(0xFFDCFCE7),
  warningDark: const Color(0xFF92400E),
  error: const Color(0xFFB91C1C),
  errorDark: const Color(0xFF991B1B),
  info: const Color(0xFF6D28D9),
  infoLight: const Color(0xFFEDE9FE),

  // Shadows and overlays
  shadow: const Color(0x0D0F172A),
  shadowStrong: const Color(0x1A0F172A),
  scrim: const Color(0x730F172A),

  // Launch screen (3D logo stage)
  extrusionNear: const Color(0xFF334155),
  extrusionFar: const Color(0xFF020617),
  orbit: const Color(0xFF93C5FD),
);
