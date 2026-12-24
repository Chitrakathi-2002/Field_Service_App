import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:field_service_app/core/network/paging.dart';
import 'package:field_service_app/app.dart';
import 'package:field_service_app/core/providers/core_providers.dart';
import 'package:field_service_app/features/admin/application/admin_providers.dart';
import 'package:field_service_app/features/admin/data/admin_repository.dart';
import 'package:field_service_app/features/auth/application/auth_notifier.dart';
import 'package:field_service_app/features/auth/data/auth_models.dart';
import 'package:field_service_app/features/auth/data/auth_repository.dart';
import 'package:field_service_app/features/dashboard/application/dashboard_provider.dart';
import 'package:field_service_app/features/dashboard/data/dashboard_repository.dart';
import 'package:field_service_app/routing/app_router.dart';

const _admin = UserProfile(
  id: '11111111-1111-1111-1111-111111111111',
  name: 'Admin User',
  email: 'admin@example.com',
  mobile: '9000000001',
  role: UserRole.salesAdministrator,
  isActive: true,
);

class _FakeAuthRepository implements AuthRepository {
  final UserProfile? restored;
  _FakeAuthRepository(this.restored);

  @override
  Future<UserProfile?> restoreSession() async => restored;

  @override
  Future<void> logout() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAdminRepository implements AdminRepository {
  final List<UserProfile> pending;
  _FakeAdminRepository(this.pending);

  @override
  Future<PagedList<UserProfile>> usersPage(PageQuery query, {required UserStatus status}) async =>
      status == UserStatus.pending
      ? PagedList(pending, pending.length)
      : const PagedList([_admin], 1);

  @override
  Future<List<TeamSummary>> listTeams() async => const [
    TeamSummary(id: 't1', name: 'Alpha', isActive: true, memberCount: 2),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _dashboardOverride = dashboardDataProvider.overrideWith(
  (ref) async => const DashboardData(
    role: UserRole.salesAdministrator,
    scopeLabel: 'Organization Overview',
    metrics: [],
  ),
);

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(FieldServiceApp)));

void main() {
  testWidgets('signed-out user lands on welcome and can open sign-in', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(_FakeAuthRepository(null))],
        child: const FieldServiceApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('REQUEST ACCESS'), findsOneWidget);
    await tester.ensureVisible(find.text('SIGN IN'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SIGN IN'));
    await tester.pumpAndSettle();
    expect(find.text('Forgot password?'), findsOneWidget);
  });

  testWidgets('session expiry from the network layer signs the user out', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository(_admin)),
          _dashboardOverride,
        ],
        child: const FieldServiceApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining(RegExp(r'^Good (morning|afternoon|evening), Admin$')),
      findsOneWidget,
    );

    _container(tester).read(sessionEventsProvider).notifyExpired();
    await tester.pumpAndSettle();

    expect(find.textContaining(RegExp(r'^Good (morning|afternoon|evening), Admin$')), findsNothing);
    expect(find.text('Forgot password?'), findsOneWidget);
  });

  testWidgets('admin sees pending access requests with approve and reject', (tester) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final pending = UserProfile(
      id: '33333333-3333-3333-3333-333333333333',
      name: 'Priya Nair',
      email: 'priya@example.com',
      mobile: '9000000003',
      role: UserRole.fieldSalesExecutive,
      isActive: false,
      status: UserStatus.pending,
      createdAt: DateTime.utc(2026, 12, 1, 10),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository(_admin)),
          adminRepositoryProvider.overrideWithValue(_FakeAdminRepository([pending])),
          _dashboardOverride,
        ],
        child: const FieldServiceApp(),
      ),
    );
    await tester.pumpAndSettle();

    _container(tester).read(appRouterProvider).go('/users');
    await tester.pumpAndSettle();

    expect(find.text('Pending requests (1)'), findsOneWidget);
    await tester.tap(find.text('Pending requests (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Priya Nair'), findsOneWidget);
    expect(find.text('Approve'), findsOneWidget);
    expect(find.text('Reject'), findsOneWidget);

    await tester.tap(find.text('Approve'));
    await tester.pumpAndSettle();
    expect(find.text('Approve Priya Nair'), findsOneWidget);
    expect(find.text('Role'), findsOneWidget);
  });
}
