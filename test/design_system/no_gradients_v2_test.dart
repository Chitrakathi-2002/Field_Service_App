// V2 is a flat theme: no gradients may be drawn on any screen, including the splash animation.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:field_service_app/app.dart';
import 'package:field_service_app/core/theme/app_colors.dart';
import 'package:field_service_app/core/theme/palettes/palette_v2.dart';
import 'package:field_service_app/core/theme/theme_version.dart';
import 'package:field_service_app/features/auth/application/auth_notifier.dart';
import 'package:field_service_app/features/auth/data/auth_models.dart';

import '../support/fake_app.dart';

class _SignedOut extends AuthNotifier {
  @override
  Future<UserProfile?> build() async => null;
}

void _expectNoGradients(WidgetTester tester, String where) {
  expect(find.byType(ShaderMask), findsNothing, reason: 'ShaderMask drawn on $where');
  for (final widget in tester.widgetList<DecoratedBox>(find.byType(DecoratedBox))) {
    final decoration = widget.decoration;
    if (decoration is BoxDecoration) {
      expect(decoration.gradient, isNull, reason: 'Gradient drawn on $where');
    }
  }
}

void main() {
  setUpAll(loadAppFonts);
  tearDown(() => AppColors.use(AppThemeVersion.atStart.palette));

  test('paletteV2 disables every palette gradient', () {
    expect(paletteV2.usesGradients, isFalse);
    expect(paletteV2.primaryGradient, isNull);
    expect(paletteV2.growthGradient, isNull);
    expect(paletteV2.splashBackgroundGradient, isNull);
    expect(paletteV2.splashTitleGradient, isNull);
    expect(paletteV2.splashSweepGradient(0.5), isNull);
  });

  testWidgets('splash draws no gradients during its animation in V2', (tester) async {
    AppColors.use(paletteV2);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authProvider.overrideWith(_SignedOut.new)],
        child: const FieldServiceApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1000));
    _expectNoGradients(tester, 'splash @ 1000ms');

    await tester.pump(const Duration(milliseconds: 1200));
    _expectNoGradients(tester, 'splash @ 2200ms');

    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pumpAndSettle();
  });

  final screens = [
    ('welcome', null, '/welcome'),
    ('login', null, '/login'),
    ('register', null, '/register'),
    ('forgot_password', null, '/forgot-password'),
    ('dashboard_executive', executive, '/dashboard'),
    ('dashboard_admin', admin, '/dashboard'),
    ('customers', supervisor, '/customers'),
    ('reports', admin, '/reports'),
    ('profile', supervisor, '/profile'),
  ];

  for (final (name, user, route) in screens) {
    testWidgets('$name draws no gradients in V2', (tester) async {
      AppColors.use(paletteV2);
      await openApp(tester, user: user, route: route);
      await tester.pumpAndSettle();
      _expectNoGradients(tester, name);
    });
  }
}
