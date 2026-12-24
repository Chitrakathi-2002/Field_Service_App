import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import 'palettes/app_palette.dart';
import 'palettes/palette_v1.dart';
import 'palettes/palette_v2.dart';

/// The colour themes of the app. To add V3: write `palettes/palette_v3.dart`, add `v3` here and
/// to [palette]. See FOLDER_STRUCTURE.md, section 5.
enum AppThemeVersion {
  v1,
  v2;

  /// The theme of a build that does not set the `APP_THEME` flag. Change this line to release
  /// the app in another theme, or to go back.
  static const AppThemeVersion standard = v1;

  AppPalette get palette => switch (this) {
    v1 => paletteV1,
    v2 => paletteV2,
  };

  /// The theme the app starts with: the `APP_THEME` flag, else [standard].
  static final AppThemeVersion atStart = parse(AppConfig.appTheme);

  static AppThemeVersion parse(String flag) {
    final name = flag.trim().toLowerCase();
    if (name.isEmpty) return standard;
    for (final version in values) {
      if (version.name == name) return version;
    }
    debugPrint('APP_THEME "$flag" is not a theme; using ${standard.name}.');
    return standard;
  }
}
