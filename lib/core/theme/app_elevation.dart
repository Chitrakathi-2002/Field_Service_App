import 'package:flutter/widgets.dart';

import 'app_colors.dart';

/// Three shadow levels. Cards use [low]; floating surfaces (menus, banners) use [medium];
/// [high] is reserved for elements that sit above everything else.
abstract final class AppShadows {
  static const List<BoxShadow> none = [];

  static const List<BoxShadow> low = [
    BoxShadow(color: AppColors.shadow, blurRadius: 6, offset: Offset(0, 2)),
  ];

  static const List<BoxShadow> medium = [
    BoxShadow(color: AppColors.shadow, blurRadius: 12, offset: Offset(0, 4)),
  ];

  static const List<BoxShadow> high = [
    BoxShadow(color: AppColors.shadowStrong, blurRadius: 24, offset: Offset(0, 8)),
  ];
}
