import 'package:flutter/painting.dart';

/// Every colour a theme version has to define. Values are written only in the `palette_v*.dart`
/// files; widgets read them through `AppColors`.
///
/// A new colour is added here as `required`, so no version can forget it. In V1 give it the
/// colour that place shows today, so V1 keeps looking the same.
class AppPalette {
  // Brand
  final Color primary;
  final Color primaryDark;
  final Color primaryLight;
  final Color teal;
  final Color tealLight;
  final Color accent;
  final Color accentBright;
  final Color accentDark;
  final Color accentLight;

  // Neutrals
  final Color white;
  final Color black;
  final Color transparent;

  // Surfaces
  final Color background;
  final Color backgroundAlt;
  final Color surface;
  final Color surfaceAlt;
  final Color skeleton;
  final Color brandSurface;
  final Color heroSurface;
  final bool usesGradients;

  // Text
  final Color textPrimary;
  final Color textDark;
  final Color textSecondary;
  final Color textLight;
  final Color textHint;
  final Color textOnDarkMuted;

  // Borders
  final Color border;
  final Color borderLight;
  final Color grey500;

  // Status
  final Color success;
  final Color successDark;
  final Color successLight;
  final Color warning;
  final Color warningDark;
  final Color warningLight;
  final Color error;
  final Color errorDark;
  final Color errorLight;
  final Color errorOnDark;
  final Color info;
  final Color infoLight;

  // Shadows and overlays
  final Color shadow;
  final Color shadowStrong;
  final Color scrim;

  // Translucent layers on the navy brand surfaces (welcome, auth, navigation)
  final Color surfaceOnDark;
  final Color hoverOnDark;
  final Color borderOnDark;
  final Color chipOnDark;
  final Color chipOnDarkShade;
  final Color ringOnDark;
  final Color trackOnDark;

  // Launch screen (3D logo stage)
  final Color splashGlow;
  final Color extrusionNear;
  final Color extrusionFar;
  final Color orbit;
  final Color mint;
  final Color highlight;
  final Color highlightClear;

  const AppPalette({
    required this.primary,
    required this.primaryDark,
    required this.primaryLight,
    required this.teal,
    required this.tealLight,
    required this.accent,
    required this.accentBright,
    required this.accentDark,
    required this.accentLight,
    required this.white,
    required this.black,
    required this.transparent,
    required this.background,
    required this.backgroundAlt,
    required this.surface,
    required this.surfaceAlt,
    required this.skeleton,
    required this.brandSurface,
    required this.heroSurface,
    required this.usesGradients,
    required this.textPrimary,
    required this.textDark,
    required this.textSecondary,
    required this.textLight,
    required this.textHint,
    required this.textOnDarkMuted,
    required this.border,
    required this.borderLight,
    required this.grey500,
    required this.success,
    required this.successDark,
    required this.successLight,
    required this.warning,
    required this.warningDark,
    required this.warningLight,
    required this.error,
    required this.errorDark,
    required this.errorLight,
    required this.errorOnDark,
    required this.info,
    required this.infoLight,
    required this.shadow,
    required this.shadowStrong,
    required this.scrim,
    required this.surfaceOnDark,
    required this.hoverOnDark,
    required this.borderOnDark,
    required this.chipOnDark,
    required this.chipOnDarkShade,
    required this.ringOnDark,
    required this.trackOnDark,
    required this.splashGlow,
    required this.extrusionNear,
    required this.extrusionFar,
    required this.orbit,
    required this.mint,
    required this.highlight,
    required this.highlightClear,
  });

  /// A new version that differs from this one only in the given colours.
  AppPalette copyWith({
    Color? primary,
    Color? primaryDark,
    Color? primaryLight,
    Color? teal,
    Color? tealLight,
    Color? accent,
    Color? accentBright,
    Color? accentDark,
    Color? accentLight,
    Color? white,
    Color? black,
    Color? transparent,
    Color? background,
    Color? backgroundAlt,
    Color? surface,
    Color? surfaceAlt,
    Color? skeleton,
    Color? brandSurface,
    Color? heroSurface,
    bool? usesGradients,
    Color? textPrimary,
    Color? textDark,
    Color? textSecondary,
    Color? textLight,
    Color? textHint,
    Color? textOnDarkMuted,
    Color? border,
    Color? borderLight,
    Color? grey500,
    Color? success,
    Color? successDark,
    Color? successLight,
    Color? warning,
    Color? warningDark,
    Color? warningLight,
    Color? error,
    Color? errorDark,
    Color? errorLight,
    Color? errorOnDark,
    Color? info,
    Color? infoLight,
    Color? shadow,
    Color? shadowStrong,
    Color? scrim,
    Color? surfaceOnDark,
    Color? hoverOnDark,
    Color? borderOnDark,
    Color? chipOnDark,
    Color? chipOnDarkShade,
    Color? ringOnDark,
    Color? trackOnDark,
    Color? splashGlow,
    Color? extrusionNear,
    Color? extrusionFar,
    Color? orbit,
    Color? mint,
    Color? highlight,
    Color? highlightClear,
  }) => AppPalette(
    primary: primary ?? this.primary,
    primaryDark: primaryDark ?? this.primaryDark,
    primaryLight: primaryLight ?? this.primaryLight,
    teal: teal ?? this.teal,
    tealLight: tealLight ?? this.tealLight,
    accent: accent ?? this.accent,
    accentBright: accentBright ?? this.accentBright,
    accentDark: accentDark ?? this.accentDark,
    accentLight: accentLight ?? this.accentLight,
    white: white ?? this.white,
    black: black ?? this.black,
    transparent: transparent ?? this.transparent,
    background: background ?? this.background,
    backgroundAlt: backgroundAlt ?? this.backgroundAlt,
    surface: surface ?? this.surface,
    surfaceAlt: surfaceAlt ?? this.surfaceAlt,
    skeleton: skeleton ?? this.skeleton,
    brandSurface: brandSurface ?? this.brandSurface,
    heroSurface: heroSurface ?? this.heroSurface,
    usesGradients: usesGradients ?? this.usesGradients,
    textPrimary: textPrimary ?? this.textPrimary,
    textDark: textDark ?? this.textDark,
    textSecondary: textSecondary ?? this.textSecondary,
    textLight: textLight ?? this.textLight,
    textHint: textHint ?? this.textHint,
    textOnDarkMuted: textOnDarkMuted ?? this.textOnDarkMuted,
    border: border ?? this.border,
    borderLight: borderLight ?? this.borderLight,
    grey500: grey500 ?? this.grey500,
    success: success ?? this.success,
    successDark: successDark ?? this.successDark,
    successLight: successLight ?? this.successLight,
    warning: warning ?? this.warning,
    warningDark: warningDark ?? this.warningDark,
    warningLight: warningLight ?? this.warningLight,
    error: error ?? this.error,
    errorDark: errorDark ?? this.errorDark,
    errorLight: errorLight ?? this.errorLight,
    errorOnDark: errorOnDark ?? this.errorOnDark,
    info: info ?? this.info,
    infoLight: infoLight ?? this.infoLight,
    shadow: shadow ?? this.shadow,
    shadowStrong: shadowStrong ?? this.shadowStrong,
    scrim: scrim ?? this.scrim,
    surfaceOnDark: surfaceOnDark ?? this.surfaceOnDark,
    hoverOnDark: hoverOnDark ?? this.hoverOnDark,
    borderOnDark: borderOnDark ?? this.borderOnDark,
    chipOnDark: chipOnDark ?? this.chipOnDark,
    chipOnDarkShade: chipOnDarkShade ?? this.chipOnDarkShade,
    ringOnDark: ringOnDark ?? this.ringOnDark,
    trackOnDark: trackOnDark ?? this.trackOnDark,
    splashGlow: splashGlow ?? this.splashGlow,
    extrusionNear: extrusionNear ?? this.extrusionNear,
    extrusionFar: extrusionFar ?? this.extrusionFar,
    orbit: orbit ?? this.orbit,
    mint: mint ?? this.mint,
    highlight: highlight ?? this.highlight,
    highlightClear: highlightClear ?? this.highlightClear,
  );

  // Worked out from the colours above, so they follow a new version by themselves.
  Color get secondary => teal;
  Color get accentDisabled => accent.withValues(alpha: 0.5);
  Color get errorDisabled => error.withValues(alpha: 0.5);
  Color get primaryDisabled => primary.withValues(alpha: 0.5);
  Color get accentTint16 => accent.withValues(alpha: 0.16);
  Color get accentTint18 => accent.withValues(alpha: 0.18);
  Color get infoTint35 => info.withValues(alpha: 0.35);

  /// Gradients are used sparingly: brand surfaces only, and disabled when [usesGradients] is false.
  LinearGradient? get primaryGradient => usesGradients
      ? LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primaryDark, primary, teal],
        )
      : null;

  LinearGradient? get growthGradient => usesGradients
      ? LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [primary, teal, accent],
        )
      : null;

  RadialGradient? get splashBackgroundGradient => usesGradients
      ? RadialGradient(
          center: const Alignment(0, -0.25),
          radius: 1.15,
          colors: [splashGlow, primary, primaryDark],
          stops: const [0, 0.45, 1],
        )
      : null;

  LinearGradient? get splashTitleGradient =>
      usesGradients ? LinearGradient(colors: [white, mint]) : null;

  LinearGradient? splashSweepGradient(double progress) {
    if (!usesGradients) return null;
    final c = -0.25 + progress * 1.5;
    double s(double v) => v.clamp(0.0, 1.0);
    return LinearGradient(
      begin: const Alignment(-1, -0.6),
      end: const Alignment(1, 0.6),
      colors: [highlightClear, highlight, highlightClear],
      stops: [s(c - 0.14), s(c), s(c + 0.14)],
    );
  }
}
