import 'package:flutter/painting.dart';

import 'palettes/app_palette.dart';
import 'theme_version.dart';

/// The colours of the theme in use. Widgets use these names (or [FsTone]) and never a literal,
/// so one flag changes the whole app. `test/design_system` enforces this.
///
/// The values are in `palettes/`. They can change while the app runs, so they are not `const`:
/// read them in `build`, never keep one in a field.
abstract final class AppColors {
  static AppPalette _palette = AppThemeVersion.atStart.palette;

  /// Only for `showPalette`, which also redraws the app.
  static void use(AppPalette palette) => _palette = palette;

  // Brand
  static Color get primary => _palette.primary;
  static Color get primaryDark => _palette.primaryDark;
  static Color get primaryLight => _palette.primaryLight;
  static Color get teal => _palette.teal;
  static Color get tealLight => _palette.tealLight;
  static Color get secondary => _palette.secondary;
  static Color get accent => _palette.accent;
  static Color get accentBright => _palette.accentBright;
  static Color get accentDark => _palette.accentDark;
  static Color get accentLight => _palette.accentLight;

  // Neutrals
  static Color get white => _palette.white;
  static Color get black => _palette.black;
  static Color get transparent => _palette.transparent;

  // Surfaces
  static Color get background => _palette.background;
  static Color get backgroundAlt => _palette.backgroundAlt;
  static Color get surface => _palette.surface;
  static Color get surfaceAlt => _palette.surfaceAlt;
  static Color get skeleton => _palette.skeleton;
  static Color get brandSurface => _palette.brandSurface;
  static Color get heroSurface => _palette.heroSurface;
  static bool get usesGradients => _palette.usesGradients;

  // Text
  static Color get textPrimary => _palette.textPrimary;
  static Color get textDark => _palette.textDark;
  static Color get textSecondary => _palette.textSecondary;
  static Color get textLight => _palette.textLight;
  static Color get textHint => _palette.textHint;
  static Color get textOnDarkMuted => _palette.textOnDarkMuted;

  // Borders
  static Color get border => _palette.border;
  static Color get borderLight => _palette.borderLight;
  static Color get grey500 => _palette.grey500;

  // Status
  static Color get success => _palette.success;
  static Color get successDark => _palette.successDark;
  static Color get successLight => _palette.successLight;
  static Color get warning => _palette.warning;
  static Color get warningDark => _palette.warningDark;
  static Color get warningLight => _palette.warningLight;
  static Color get error => _palette.error;
  static Color get errorDark => _palette.errorDark;
  static Color get errorLight => _palette.errorLight;
  static Color get errorOnDark => _palette.errorOnDark;
  static Color get info => _palette.info;
  static Color get infoLight => _palette.infoLight;

  // Shadows and overlays
  static Color get shadow => _palette.shadow;
  static Color get shadowStrong => _palette.shadowStrong;
  static Color get scrim => _palette.scrim;

  // Translucent layers on the navy brand surfaces (welcome, auth, navigation)
  static Color get surfaceOnDark => _palette.surfaceOnDark;
  static Color get hoverOnDark => _palette.hoverOnDark;
  static Color get borderOnDark => _palette.borderOnDark;
  static Color get chipOnDark => _palette.chipOnDark;
  static Color get chipOnDarkShade => _palette.chipOnDarkShade;
  static Color get ringOnDark => _palette.ringOnDark;
  static Color get trackOnDark => _palette.trackOnDark;

  // Launch screen (3D logo stage)
  static Color get splashGlow => _palette.splashGlow;
  static Color get extrusionNear => _palette.extrusionNear;
  static Color get extrusionFar => _palette.extrusionFar;
  static Color get orbit => _palette.orbit;
  static Color get mint => _palette.mint;
  static Color get highlight => _palette.highlight;
  static Color get highlightClear => _palette.highlightClear;

  // See-through shades
  static Color get accentDisabled => _palette.accentDisabled;
  static Color get errorDisabled => _palette.errorDisabled;
  static Color get primaryDisabled => _palette.primaryDisabled;
  static Color get accentTint16 => _palette.accentTint16;
  static Color get accentTint18 => _palette.accentTint18;
  static Color get infoTint35 => _palette.infoTint35;

  // Gradients (used sparingly: brand surfaces only; null when usesGradients is false)
  static LinearGradient? get primaryGradient => _palette.primaryGradient;
  static LinearGradient? get growthGradient => _palette.growthGradient;
  static RadialGradient? get splashBackgroundGradient => _palette.splashBackgroundGradient;
  static LinearGradient? get splashTitleGradient => _palette.splashTitleGradient;
  static LinearGradient? splashSweepGradient(double progress) =>
      _palette.splashSweepGradient(progress);
}

/// Semantic colour pairs for badges, icon tiles and banners. Pick by meaning, not by look.
enum FsTone {
  neutral,
  brand,
  teal,
  success,
  warning,
  danger,
  info;

  Color get foreground => switch (this) {
    neutral => AppColors.textSecondary,
    brand => AppColors.accentDark,
    teal => AppColors.teal,
    success => AppColors.successDark,
    warning => AppColors.warningDark,
    danger => AppColors.error,
    info => AppColors.info,
  };

  Color get background => switch (this) {
    neutral => AppColors.surfaceAlt,
    brand => AppColors.accentLight,
    teal => AppColors.tealLight,
    success => AppColors.successLight,
    warning => AppColors.warningLight,
    danger => AppColors.errorLight,
    info => AppColors.infoLight,
  };
}
