import 'package:flutter/material.dart';

import 'app_colors.dart';

/// One type scale for the whole app. Text is set in Inter (bundled, SIL Open Font License),
/// applied once through [ThemeData.fontFamily]; these styles only set size, weight and colour.
///
/// For a variant (another colour on a dark surface, say) use `copyWith` on one of these rather
/// than writing a new `TextStyle`.
abstract final class AppTextStyles {
  static const String fontFamily = 'Inter';

  /// Numbers that line up in columns and do not jitter when they change.
  static const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

  // Brand and page level
  static const TextStyle brandTitle = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textLight,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    height: 1.1,
    letterSpacing: 0.5,
  );

  static const TextStyle pageTitle = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    fontSize: 19,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle appBarTitle = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textLight,
    fontSize: 17,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.3,
  );

  // Titles
  static const TextStyle titleLarge = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    fontSize: 20,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle titleMedium = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle titleSmall = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );

  // Body
  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    color: AppColors.textDark,
    height: 1.4,
  );

  static const TextStyle bodySecondary = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    color: AppColors.textSecondary,
    height: 1.4,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    color: AppColors.textSecondary,
  );

  // Labels
  static const TextStyle label = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.textDark,
  );

  static const TextStyle badge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
  );

  /// Small capitals-style section heading, e.g. navigation groups.
  static const TextStyle overline = TextStyle(
    fontFamily: fontFamily,
    fontSize: 10.5,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.1,
    color: AppColors.textSecondary,
  );

  static const TextStyle navLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13.5,
    fontWeight: FontWeight.w500,
  );

  // Numbers
  static const TextStyle metric = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 1.1,
    fontFeatures: _tabular,
  );

  static const TextStyle amount = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    fontFeatures: _tabular,
  );

  // Forms
  static const TextStyle inputLabel = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColors.textDark,
  );

  static const TextStyle inputHint = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textHint,
    fontSize: 13,
  );

  static const TextStyle inputText = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    color: AppColors.textPrimary,
  );

  static const TextStyle buttonText = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: AppColors.textLight,
    letterSpacing: 0.3,
  );

  static const TextStyle linkText = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    color: AppColors.accent,
    fontWeight: FontWeight.w600,
  );
}
