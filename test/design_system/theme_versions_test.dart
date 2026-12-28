// The rules of the colour themes: released themes never change, and every theme is readable.
import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:field_service_app/core/theme/app_colors.dart';
import 'package:field_service_app/core/theme/palettes/app_palette.dart';
import 'package:field_service_app/core/theme/palettes/palette_v1.dart';
import 'package:field_service_app/core/theme/palettes/palette_v2.dart';
import 'package:field_service_app/core/theme/theme_version.dart';

import '../support/palette_colors.dart';

/// V1 as released. When V2 is released, add its values here in the same way.
const _v1 = {
  'primary': 0xFF0E214D,
  'primaryDark': 0xFF081533,
  'primaryLight': 0xFF1A3A73,
  'teal': 0xFF0F6270,
  'tealLight': 0xFFE0F2F4,
  'accent': 0xFF08A878,
  'accentBright': 0xFF0FC283,
  'accentDark': 0xFF06825D,
  'accentLight': 0xFFE6F7F1,
  'white': 0xFFFFFFFF,
  'black': 0xFF000000,
  'transparent': 0x00000000,
  'background': 0xFFF4F8FA,
  'backgroundAlt': 0xFFEAF2F5,
  'surface': 0xFFFFFFFF,
  'surfaceAlt': 0xFFF8FAFC,
  'skeleton': 0xFFE8EEF3,
  'brandSurface': 0xFF0E214D,
  'heroSurface': 0xFF0E214D,
  'textPrimary': 0xFF0E214D,
  'textDark': 0xFF1E293B,
  'textSecondary': 0xFF64748B,
  'textLight': 0xFFFFFFFF,
  'textHint': 0xFF94A3B8,
  'textOnDarkMuted': 0xB3FFFFFF,
  'border': 0xFFCBD5E1,
  'borderLight': 0xFFE2E8F0,
  'grey500': 0xFF64748B,
  'success': 0xFF08A878,
  'successDark': 0xFF06825D,
  'successLight': 0xFFE6F7F1,
  'warning': 0xFFF59E0B,
  'warningDark': 0xFFB45309,
  'warningLight': 0xFFFEF3C7,
  'error': 0xFFDC2626,
  'errorDark': 0xFFB91C1C,
  'errorLight': 0xFFFEE2E2,
  'errorOnDark': 0xFFFCA5A5,
  'info': 0xFF0284C7,
  'infoLight': 0xFFE0F2FE,
  'shadow': 0x0D0E214D,
  'shadowStrong': 0x1A0E214D,
  'scrim': 0x730E214D,
  'surfaceOnDark': 0x14FFFFFF,
  'hoverOnDark': 0x0FFFFFFF,
  'borderOnDark': 0x29FFFFFF,
  'chipOnDark': 0x2EFFFFFF,
  'chipOnDarkShade': 0x2E000000,
  'ringOnDark': 0x3DFFFFFF,
  'trackOnDark': 0x22FFFFFF,
  'splashGlow': 0xFF14456A,
  'extrusionNear': 0xFF0B5C5A,
  'extrusionFar': 0xFF041026,
  'orbit': 0xFF7FD8E6,
  'mint': 0xFFBFF3E0,
  'highlight': 0x8CFFFFFF,
  'highlightClear': 0x00FFFFFF,
};

/// V2 as released. Put any future colour changes in V3.
const _v2 = {
  'primary': 0xFF1E293B,
  'primaryDark': 0xFF0F172A,
  'primaryLight': 0xFF334155,
  'teal': 0xFF0F766E,
  'tealLight': 0xFFCCFBF1,
  'accent': 0xFF2563EB,
  'accentBright': 0xFF60A5FA,
  'accentDark': 0xFF1D4ED8,
  'accentLight': 0xFFDBEAFE,
  'white': 0xFFFFFFFF,
  'black': 0xFF000000,
  'transparent': 0x00000000,
  'background': 0xFFF1F5F9,
  'backgroundAlt': 0xFFE2E8F0,
  'surface': 0xFFFFFFFF,
  'surfaceAlt': 0xFFF8FAFC,
  'skeleton': 0xFFE2E8F0,
  'brandSurface': 0xFF0F172A,
  'heroSurface': 0xFF1E3A8A,
  'textPrimary': 0xFF1E293B,
  'textDark': 0xFF1E293B,
  'textSecondary': 0xFF475569,
  'textLight': 0xFFFFFFFF,
  'textHint': 0xFF64748B,
  'textOnDarkMuted': 0xB3FFFFFF,
  'border': 0xFFCBD5E1,
  'borderLight': 0xFFE2E8F0,
  'grey500': 0xFF64748B,
  'success': 0xFF16A34A,
  'successDark': 0xFF166534,
  'successLight': 0xFFDCFCE7,
  'warning': 0xFFF59E0B,
  'warningDark': 0xFF92400E,
  'warningLight': 0xFFFEF3C7,
  'error': 0xFFB91C1C,
  'errorDark': 0xFF991B1B,
  'errorLight': 0xFFFEE2E2,
  'errorOnDark': 0xFFFCA5A5,
  'info': 0xFF6D28D9,
  'infoLight': 0xFFEDE9FE,
  'shadow': 0x0D0F172A,
  'shadowStrong': 0x1A0F172A,
  'scrim': 0x730F172A,
  'surfaceOnDark': 0x14FFFFFF,
  'hoverOnDark': 0x0FFFFFFF,
  'borderOnDark': 0x29FFFFFF,
  'chipOnDark': 0x2EFFFFFF,
  'chipOnDarkShade': 0x2E000000,
  'ringOnDark': 0x3DFFFFFF,
  'trackOnDark': 0x22FFFFFF,
  'splashGlow': 0xFF14456A,
  'extrusionNear': 0xFF334155,
  'extrusionFar': 0xFF020617,
  'orbit': 0xFF93C5FD,
  'mint': 0xFFBFF3E0,
  'highlight': 0x8CFFFFFF,
  'highlightClear': 0x00FFFFFF,
};

Color _over(Color fg, Color bg) {
  if (fg.a >= 1.0) return fg;
  final a = fg.a;
  return Color.from(
    alpha: 1.0,
    red: fg.r * a + bg.r * (1.0 - a),
    green: fg.g * a + bg.g * (1.0 - a),
    blue: fg.b * a + bg.b * (1.0 - a),
  );
}

double contrast(Color a, Color b) {
  final (x, y) = (_over(a, b).computeLuminance(), b.computeLuminance());
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

/// Text and the colour it stands on.
Map<String, (Color, Color)> pairsOf(AppPalette p) => {
  'button text': (p.white, p.accent),
  'delete button text': (p.white, p.error),
  'app bar text': (p.textLight, p.primaryDark),
  'text on navy': (p.textLight, p.primary),
  'selected menu item': (p.accentBright, p.primaryDark),
  'banner title': (p.textLight, p.heroSurface),
  'banner muted text': (p.textOnDarkMuted, p.heroSurface),
  'login subtitle': (p.textOnDarkMuted, p.brandSurface),
  'link on dark': (p.accentBright, p.brandSurface),
  'link on card': (p.accentDark, p.surface),
  'title on a card': (p.textPrimary, p.surface),
  'text on a card': (p.textDark, p.surface),
  'small text on a card': (p.textSecondary, p.surface),
  'small text on the page': (p.textSecondary, p.background),
  'input hint': (p.textHint, p.surfaceAlt),
  'neutral badge': (p.textSecondary, p.surfaceAlt),
  'brand badge': (p.accentDark, p.accentLight),
  'teal badge': (p.teal, p.tealLight),
  'success badge': (p.successDark, p.successLight),
  'warning badge': (p.warningDark, p.warningLight),
  'danger badge': (p.error, p.errorLight),
  'info badge': (p.info, p.infoLight),
};

void main() {
  test('V1 is locked', () {
    expect(
      colorsOf(paletteV1).map((name, color) => MapEntry(name, color.toARGB32())),
      _v1,
      reason: 'V1 is released. Put a changed colour in a later palette.',
    );
    expect(paletteV1.usesGradients, isTrue);
  });

  test('V2 is locked', () {
    expect(
      colorsOf(paletteV2).map((name, color) => MapEntry(name, color.toARGB32())),
      _v2,
      reason: 'V2 is released. Put a changed colour in a later palette.',
    );
    expect(paletteV2.usesGradients, isFalse);
  });

  test('a new version changes only the colours it names', () {
    const purple = Color(0xFF4C1D95);
    final changed = colorsOf(paletteV1.copyWith(primary: purple));
    expect(changed.remove('primary'), purple);
    expect(changed, colorsOf(paletteV1)..remove('primary'));
  });

  test('gradients and see-through shades follow the version', () {
    const orange = Color(0xFFEA580C);
    final p = paletteV1.copyWith(accent: orange);
    expect(p.growthGradient!.colors.last, orange);
    expect(p.accentTint16, orange.withValues(alpha: 0.16));
  });

  test('the flag picks the theme', () {
    expect(AppThemeVersion.parse('v1'), AppThemeVersion.v1);
    expect(AppThemeVersion.parse(' V2 '), AppThemeVersion.v2);
    expect(AppThemeVersion.parse(''), AppThemeVersion.standard);
    expect(AppThemeVersion.parse('v99'), AppThemeVersion.standard);
    expect(AppColors.primary, AppThemeVersion.atStart.palette.primary);
  });

  // 4.5:1 is the WCAG AA limit for text. V1 is below it in a few places and stays as it is;
  // V2 and later must reach 4.5 everywhere.
  for (final version in AppThemeVersion.values) {
    test('${version.name} is readable', () {
      final v1 = pairsOf(paletteV1);
      pairsOf(version.palette).forEach((where, pair) {
        final needed = version == AppThemeVersion.v1
            ? min(4.5, contrast(v1[where]!.$1, v1[where]!.$2))
            : 4.5;
        expect(
          contrast(pair.$1, pair.$2),
          greaterThanOrEqualTo(needed - 0.01),
          reason: '$where in ${version.name}',
        );
      });
    });
  }
}
