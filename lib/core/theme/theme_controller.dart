import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import 'app_colors.dart';
import 'palettes/app_palette.dart';
import 'theme_version.dart';

/// The theme on screen. [ThemeController.select] changes it while the app runs; the next start
/// uses the `APP_THEME` flag again.
final themeControllerProvider = NotifierProvider<ThemeController, AppThemeVersion>(
  ThemeController.new,
);

class ThemeController extends Notifier<AppThemeVersion> {
  @override
  AppThemeVersion build() => AppThemeVersion.atStart;

  void select(AppThemeVersion version) {
    if (version == state) return;
    state = version;
    showPalette(version.palette);
  }
}

/// Whether Profile offers the theme choice. For comparing themes during development only.
final themeChoiceProvider = Provider<bool>((ref) => AppConfig.appEnv == 'development');

/// Draws the whole app in [palette]. Every widget is rebuilt, because a `const` widget, or one
/// that reads nothing from its context, would keep the old colours. Screens, typed text and
/// scroll positions stay as they are.
void showPalette(AppPalette palette) {
  AppColors.use(palette);
  void rebuild(Element element) {
    element.markNeedsBuild();
    element.visitChildren(rebuild);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(rebuild);
}
