import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:field_service_app/app.dart';
import 'package:field_service_app/core/layout/breakpoints.dart';
import 'package:field_service_app/core/widgets/fs_avatar.dart';
import 'package:field_service_app/core/widgets/fs_card.dart';
import 'package:field_service_app/features/auth/application/auth_notifier.dart';
import 'package:field_service_app/features/auth/data/auth_models.dart';
import 'package:field_service_app/features/dashboard/application/dashboard_provider.dart';
import 'package:field_service_app/features/dashboard/data/dashboard_repository.dart';
import 'package:field_service_app/features/dashboard/presentation/dashboard_screen.dart';

const _admin = UserProfile(
  id: '11111111-1111-1111-1111-111111111111',
  name: 'Rohan Deshmukh (Admin)',
  email: 'admin@example.com',
  mobile: '9000000001',
  role: UserRole.salesAdministrator,
  isActive: true,
);

class _FakeAuth extends AuthNotifier {
  @override
  Future<UserProfile?> build() async => _admin;
}

Future<void> _pumpAt(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authProvider.overrideWith(_FakeAuth.new),
        dashboardDataProvider.overrideWith(
          (ref) async => const DashboardData(
            role: UserRole.salesAdministrator,
            scopeLabel: 'Organization Overview',
            metrics: [
              DashboardMetric(key: 'total_users', label: 'Total Users', value: '12'),
              DashboardMetric(key: 'total_teams', label: 'Sales Teams', value: '3'),
              DashboardMetric(key: 'total_customers', label: 'Customers', value: '48'),
              DashboardMetric(key: 'active_leads', label: 'Active Leads', value: '9'),
            ],
          ),
        ),
      ],
      child: const FieldServiceApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('breakpoints', () {
    expect(ScreenSize.fromWidth(390), ScreenSize.compact);
    expect(ScreenSize.fromWidth(834), ScreenSize.medium);
    expect(ScreenSize.fromWidth(1440), ScreenSize.expanded);
  });

  test('avatar initials ignore bracketed suffixes', () {
    expect(FsAvatar.initials('Rohan Deshmukh (Admin)'), 'RD');
    expect(FsAvatar.initials('priya'), 'P');
    expect(FsAvatar.initials('   '), 'U');
  });

  testWidgets('phone uses the bottom navigation bar', (tester) async {
    await _pumpAt(tester, const Size(390, 844));
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop uses a sidebar and no bottom bar', (tester) async {
    await _pumpAt(tester, const Size(1440, 900));
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Lead Pipeline'), findsWidgets); // sidebar entry
    expect(find.text('Sign out'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('very large letters grow the page but hardly the bottom bar', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pumpAt(tester, const Size(390, 844));
    double scaled(Finder f) => MediaQuery.textScalerOf(tester.element(f)).scale(10);
    final bar = find.byType(NavigationBar);
    expect(scaled(find.descendant(of: bar, matching: find.text('Users'))), closeTo(11, 0.01));
    expect(scaled(find.byType(DashboardScreen)), 20);
  });

  testWidgets('Back closes the menu, returns to Home and only then leaves the app', (tester) async {
    await _pumpAt(tester, const Size(580, 1000));
    final appExits = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      call,
    ) async {
      if (call.method == 'SystemNavigator.pop') appExits.add(call.method);
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    expect(find.byType(Drawer), findsOneWidget);
    await back();
    expect(find.byType(Drawer), findsNothing);
    expect(appExits, isEmpty);

    await tester.tap(
      find.descendant(of: find.byType(NavigationBar), matching: find.text('Profile')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DashboardScreen), findsNothing);
    await back();
    expect(find.byType(DashboardScreen), findsOneWidget);
    expect(appExits, isEmpty);

    await back();
    expect(appExits, hasLength(1));
  });

  testWidgets('sideways phone keeps the menu and title clear of the camera and status bar', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(left: 40, top: 24, right: 20, bottom: 16);
    await _pumpAt(tester, const Size(850, 390));
    expect(tester.takeException(), isNull);

    final button = tester.getRect(find.byTooltip('Dashboard'));
    expect(button.left, greaterThanOrEqualTo(40));
    expect(button.width, greaterThanOrEqualTo(76));

    final title = tester.getRect(find.text('Dashboard').hitTestable().first);
    expect(title.top, greaterThanOrEqualTo(24));
    final avatar = tester.getRect(find.byType(FsAvatar).first);
    expect(avatar.top, greaterThanOrEqualTo(24));
    expect(avatar.right, lessThanOrEqualTo(830));
  });

  testWidgets('desktop metric tiles stay compact', (tester) async {
    await _pumpAt(tester, const Size(1440, 900));
    final tile = find.ancestor(of: find.text('Total Users'), matching: find.byType(FsCard));
    final box = tester.getSize(tile.first);
    expect(box.width, lessThanOrEqualTo(300));
    expect(box.height, lessThanOrEqualTo(92));
    expect(find.byType(DashboardScreen), findsOneWidget);
  });
}
