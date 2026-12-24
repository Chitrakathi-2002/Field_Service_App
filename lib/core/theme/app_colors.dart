import 'package:flutter/material.dart';

/// The only place colour values are written down. Widgets use these names (or [FsTone]) and
/// never a literal, so a palette change is a one-file edit. `test/design_system` enforces this.
///
/// Palette derived from the FIELD SERVICE logo:
/// Deep Navy (#0E214D) -> Ocean Teal (#0F6270) -> Emerald Growth (#08A878).
abstract final class AppColors {
  // Brand
  static const Color primary = Color(0xFF0E214D); // Deep Navy
  static const Color primaryDark = Color(0xFF081533); // Midnight Navy (navigation surfaces)
  static const Color primaryLight = Color(0xFF1A3A73);
  static const Color teal = Color(0xFF0F6270); // Ocean Teal
  static const Color tealLight = Color(0xFFE0F2F4);
  static const Color secondary = teal;
  static const Color accent = Color(0xFF08A878); // Emerald (growth arrow)
  static const Color accentBright = Color(0xFF0FC283);
  static const Color accentDark = Color(0xFF06825D);
  static const Color accentLight = Color(0xFFE6F7F1);

  // Neutrals
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color transparent = Color(0x00000000);

  // Surfaces
  static const Color background = Color(0xFFF4F8FA);
  static const Color backgroundAlt = Color(0xFFEAF2F5);
  static const Color surface = white;
  static const Color surfaceAlt = Color(0xFFF8FAFC);
  static const Color skeleton = Color(0xFFE8EEF3);

  // Text
  static const Color textPrimary = Color(0xFF0E214D);
  static const Color textDark = Color(0xFF1E293B);
  static const Color textSecondary = Color(0xFF64748B);
  static const Color textLight = white;
  static const Color textHint = Color(0xFF94A3B8);
  static const Color textOnDarkMuted = Color(0xB3FFFFFF); // 70% white on navy

  // Borders
  static const Color border = Color(0xFFCBD5E1);
  static const Color borderLight = Color(0xFFE2E8F0);
  static const Color grey500 = Color(0xFF64748B);

  // Status
  static const Color success = Color(0xFF08A878);
  static const Color successDark = Color(0xFF06825D);
  static const Color successLight = Color(0xFFE6F7F1);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningDark = Color(0xFFB45309);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFDC2626);
  static const Color errorDark = Color(0xFFB91C1C);
  static const Color errorLight = Color(0xFFFEE2E2);
  static const Color errorOnDark = Color(0xFFFCA5A5); // readable red on navy
  static const Color info = Color(0xFF0284C7);
  static const Color infoLight = Color(0xFFE0F2FE);

  // Shadows and overlays
  static const Color shadow = Color(0x0D0E214D);
  static const Color shadowStrong = Color(0x1A0E214D);
  static const Color scrim = Color(0x730E214D);

  // Translucent layers on the navy brand surfaces (welcome, auth, navigation)
  static const Color surfaceOnDark = Color(0x14FFFFFF); // 8% white
  static const Color hoverOnDark = Color(0x0FFFFFFF); // 6% white
  static const Color borderOnDark = Color(0x29FFFFFF); // 16% white
  static const Color chipOnDark = Color(0x2EFFFFFF); // 18% white
  static const Color chipOnDarkShade = Color(0x2E000000); // 18% black
  static const Color ringOnDark = Color(0x3DFFFFFF); // 24% white
  static const Color trackOnDark = Color(0x22FFFFFF);

  // See-through shades. Worked out at start-up (not const), so they stay exactly these alphas.
  static final Color accentDisabled = accent.withValues(alpha: 0.5);
  static final Color errorDisabled = error.withValues(alpha: 0.5);
  static final Color primaryDisabled = primary.withValues(alpha: 0.5);
  static final Color accentTint16 = accent.withValues(alpha: 0.16);
  static final Color accentTint18 = accent.withValues(alpha: 0.18);
  static final Color infoTint35 = info.withValues(alpha: 0.35);

  // Launch screen (3D logo stage)
  static const Color splashGlow = Color(0xFF14456A);
  static const Color extrusionNear = Color(0xFF0B5C5A);
  static const Color extrusionFar = Color(0xFF041026);
  static const Color orbit = Color(0xFF7FD8E6);
  static const Color mint = Color(0xFFBFF3E0);
  static const Color highlight = Color(0x8CFFFFFF);
  static const Color highlightClear = Color(0x00FFFFFF);

  // Gradients (used sparingly: brand surfaces only)
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryDark, primary, teal],
  );

  static const LinearGradient growthGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [primary, teal, accent],
  );
}

/// Semantic colour pairs for badges, icon tiles and banners. Pick by meaning, not by look.
enum FsTone {
  neutral(AppColors.textSecondary, AppColors.surfaceAlt),
  brand(AppColors.accentDark, AppColors.accentLight),
  teal(AppColors.teal, AppColors.tealLight),
  success(AppColors.successDark, AppColors.successLight),
  warning(AppColors.warningDark, AppColors.warningLight),
  danger(AppColors.error, AppColors.errorLight),
  info(AppColors.info, AppColors.infoLight);

  final Color foreground;
  final Color background;

  const FsTone(this.foreground, this.background);
}
