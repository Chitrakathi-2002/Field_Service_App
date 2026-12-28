// Golden (screenshot) tests for the key screens in V2, on phone and wide layouts.
//
// Regenerate after an intentional V2 visual change:
//   flutter test --update-goldens test/goldens/v2_key_screens_golden_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:field_service_app/core/theme/app_colors.dart';
import 'package:field_service_app/core/theme/palettes/palette_v2.dart';
import 'package:field_service_app/core/theme/theme_version.dart';
import 'package:field_service_app/features/auth/data/auth_models.dart';

import '../support/fake_app.dart';

void main() {
  setUpAll(loadAppFonts);
  tearDown(() => AppColors.use(AppThemeVersion.atStart.palette));

  final cases = <(String, UserProfile?, String, double)>[
    ('welcome', null, '/welcome', 1000),
    ('login', null, '/login', 1000),
    ('dashboard_off_duty', executive, '/dashboard', 1400),
    ('dashboard_admin', admin, '/dashboard', 1700),
    ('customers', supervisor, '/customers', 1000),
    ('reports', admin, '/reports', 1000),
    ('profile', supervisor, '/profile', 1000),
  ];

  for (final (kind, base) in [('phone', phone), ('desktop', desktop)]) {
    for (final (name, user, route, height) in cases) {
      testWidgets('v2 $name ($kind)', (tester) async {
        AppColors.use(paletteV2);
        final size = Size(base.width, height > base.height ? height : base.height);
        await openApp(tester, size: size, user: user, route: route);
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('v2/${name}_$kind.png'),
        );
      });
    }
  }
}
