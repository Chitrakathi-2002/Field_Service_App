// Changing the theme while the app runs: nothing keeps an old colour, V1 comes back exactly,
// and what the user was doing is not lost.
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:field_service_app/app.dart';
import 'package:field_service_app/core/theme/app_colors.dart';
import 'package:field_service_app/core/theme/palettes/palette_v1.dart';
import 'package:field_service_app/core/theme/palettes/palette_v2.dart';
import 'package:field_service_app/core/theme/theme_controller.dart';
import 'package:field_service_app/core/theme/theme_version.dart';

import '../support/fake_app.dart';
import '../support/palette_colors.dart';

final _other = everyColorChanged(paletteV1);

Future<Uint8List> _picture(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = (element.widget as Image).image;
      if (image is AssetImage || image is ResizeImage) await precacheImage(image, element);
    }
  });
  await tester.pumpAndSettle();
  final view = tester.binding.renderViews.first;
  return (await tester.runAsync(() async {
    final image = await (view.debugLayer! as OffsetLayer).toImage(view.paintBounds);
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    return data!.buffer.asUint8List();
  }))!;
}

int _differentPixels(Uint8List a, Uint8List b) {
  if (a.length != b.length) return a.length;
  var count = 0;
  for (var i = 0; i < a.length; i += 4) {
    if (a[i] != b[i] || a[i + 1] != b[i + 1] || a[i + 2] != b[i + 2]) count++;
  }
  return count;
}

void main() {
  setUpAll(loadAppFonts);
  tearDown(() => AppColors.use(AppThemeVersion.atStart.palette));

  final screens = [
    ('welcome', null, '/welcome', null),
    ('login', null, '/login', null),
    ('dashboard of an executive', executive, '/dashboard', null),
    ('dashboard of an admin', admin, '/dashboard', null),
    ('customers', supervisor, '/customers', null),
    ('new customer', supervisor, '/customers/new', null),
    ('leads', supervisor, '/leads', null),
    ('invoices', executive, '/invoices', null),
    ('expenses', supervisor, '/expenses', null),
    ('reports', admin, '/reports', null),
    ('analytics', admin, '/analytics', null),
    ('profile', supervisor, '/profile', null),
    ('settings', admin, '/admin/settings', null),
    ('an open dialog', supervisor, '/profile', 'Change password'),
  ];

  for (final (kind, size) in [('phone', phone), ('desktop', desktop)]) {
    for (final (name, user, route, tap) in screens) {
      testWidgets('$name ($kind) changes completely and back', (tester) async {
        Future<void> open() async {
          await openApp(tester, size: size, user: user, route: route);
          if (tap != null) await tester.tapText(tap);
        }

        AppColors.use(_other);
        await open();
        final startedInOther = await _picture(tester);
        await tester.pumpWidget(const SizedBox());

        AppColors.use(paletteV1);
        await open();
        final v1 = await _picture(tester);

        showPalette(_other);
        final switched = await _picture(tester);
        showPalette(paletteV1);
        final back = await _picture(tester);

        expect(_differentPixels(v1, switched), greaterThan(0), reason: 'nothing changed');
        expect(_differentPixels(switched, startedInOther), 0, reason: 'an old colour stayed');
        expect(_differentPixels(back, v1), 0, reason: 'V1 did not come back exactly');
      });
    }
  }

  final v2Screens = [
    ('welcome', null, '/welcome'),
    ('login', null, '/login'),
    ('dashboard of an executive', executive, '/dashboard'),
    ('dashboard of an admin', admin, '/dashboard'),
    ('customers', supervisor, '/customers'),
    ('reports', admin, '/reports'),
    ('profile', supervisor, '/profile'),
  ];

  for (final (kind, size) in [('phone', phone), ('desktop', desktop)]) {
    for (final (name, user, route) in v2Screens) {
      testWidgets('$name ($kind) switches cleanly to V2 and back', (tester) async {
        AppColors.use(paletteV2);
        await openApp(tester, size: size, user: user, route: route);
        final startedInV2 = await _picture(tester);
        await tester.pumpWidget(const SizedBox());

        AppColors.use(paletteV1);
        await openApp(tester, size: size, user: user, route: route);
        final v1 = await _picture(tester);

        showPalette(paletteV2);
        final switched = await _picture(tester);
        showPalette(paletteV1);
        final back = await _picture(tester);

        expect(_differentPixels(v1, switched), greaterThan(0), reason: 'nothing changed');
        expect(_differentPixels(switched, startedInV2), 0, reason: 'an old colour stayed');
        expect(_differentPixels(back, v1), 0, reason: 'V1 did not come back exactly');
      });
    }
  }

  testWidgets('a half-filled form survives the change', (tester) async {
    await openApp(tester, user: supervisor, route: '/customers/new');
    await tester.enterText(find.byType(TextFormField).first, 'Half typed name');
    showPalette(_other);
    await tester.pumpAndSettle();
    expect(find.text('Half typed name'), findsOneWidget);
  });

  testWidgets('Profile offers the themes in development only', (tester) async {
    await openApp(tester, user: supervisor, route: '/profile');
    expect(find.text('Theme (development only)'), findsNothing);
    await tester.pumpWidget(const SizedBox());

    await openApp(tester, user: supervisor, route: '/profile', themeChoice: true);
    final container = ProviderScope.containerOf(tester.element(find.byType(FieldServiceApp)));
    for (final version in [AppThemeVersion.v2, AppThemeVersion.v1]) {
      await tester.tapText(version.name.toUpperCase());
      expect(container.read(themeControllerProvider), version);
      expect(AppColors.primary, version.palette.primary);
    }
  });
}
